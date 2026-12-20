function validacion_cruzada_sujetos

clear; clc; close all;

c_txt    = [0.20 0.25 0.35];
c_azul   = [0.13 0.47 0.85];
c_rojo   = [0.85 0.22 0.25];
c_verde  = [0.10 0.62 0.45];
c_naranja= [0.95 0.55 0.10];
c_morado = [0.55 0.30 0.75];
c_teal   = [0.10 0.60 0.65];
c_gris   = [0.60 0.68 0.76];

set(groot, 'DefaultAxesXColor', c_txt, 'DefaultAxesYColor', c_txt, ...
           'DefaultAxesZColor', c_txt, 'DefaultAxesGridColor', c_txt, ...
           'DefaultTextColor', c_txt, 'DefaultLegendTextColor', c_txt, ...
           'DefaultAxesFontSize', 10);

p.fs_hz             = 1024;
p.H                 = 50;
p.nu                = 3;
p.ny                = 3;
p.nh                = 10;
p.ventana_ms        = 100;
p.umbral_pct        = 0.05;
p.iter_cl           = 5;
p.pct_ent           = 100;
p.recortar_entradas = true;
p.recortar_salida   = true;
p.progresivo        = true;
p.movimiento        = 'pronsup';   % 'pronsup' o 'flex'

n_sujetos = 10;
usar_paralelo = true;
n_workers = [];

if p.pct_ent <= 0 || p.pct_ent > 100
    error('pct_entrenamiento debe estar en (0, 100].');
end

if ~ismember(p.movimiento, {'pronsup', 'flex'})
    error('p.movimiento debe ser ''pronsup'' o ''flex''.');
end

base_dir = fileparts(mfilename('fullpath'));
if isempty(base_dir), base_dir = pwd; end

tr = cell(1, n_sujetos);
te = cell(1, n_sujetos);
for n = 1:n_sujetos
    tr{n} = cargar_datos(base_dir, n, 'train', p.movimiento);
    te{n} = cargar_datos(base_dir, n, 'test', p.movimiento);
    fprintf('Sujeto %d cargado (%s): train %d muestras | test %d muestras\n', n, p.movimiento, numel(tr{n}.ang), numel(te{n}.ang));
end

if usar_paralelo
    pool = gcp('nocreate');
    if isempty(pool)
        try
            if isempty(n_workers)
                parpool('local');
            else
                parpool('local', n_workers);
            end
        catch ME
            warning('No se pudo iniciar el pool paralelo (%s). Se ejecuta en serie.', ME.message);
        end
    end
end

pool = gcp('nocreate');
if isempty(pool)
    n_workers_activos = 1;
else
    n_workers_activos = pool.NumWorkers;
end
hilos_cliente = maxNumCompThreads;
ram_cliente = mem_mb();

cola = parallel.pool.DataQueue;
afterEach(cola, @(m) fprintf('%s\n', m));

res = cell(1, n_sujetos);
t_inicio = tic;
parfor k = 1:n_sujetos
    send(cola, sprintf('Inicia fold %d (test = sujeto %d)', k, k));
    res{k} = ejecutar_fold(k, n_sujetos, tr, te, p);
    send(cola, sprintf('Termina fold %d | R2 = %.4f | RMSE = %.4f | Fitness = %.2f | t_ent = %.1f s | t_pred = %.3f s', ...
        k, res{k}.R2, res{k}.RMSE, res{k}.Fitness, res{k}.t_ent, res{k}.t_pred));
end
t_total = toc(t_inicio);
fprintf('\nTiempo total: %.1f s\n', t_total);
fprintf('Workers del pool: %d | Hilos computacionales cliente: %d | RAM cliente: %.1f MB\n', n_workers_activos, hilos_cliente, ram_cliente);

R        = cellfun(@(r) r.R,        res);
R2       = cellfun(@(r) r.R2,       res);
RMSE     = cellfun(@(r) r.RMSE,     res);
Fitness  = cellfun(@(r) r.Fitness,  res);
n_train  = cellfun(@(r) r.n_train,  res);
t_orden  = cellfun(@(r) r.t_orden,  res);
t_ent    = cellfun(@(r) r.t_ent,    res);
t_pred   = cellfun(@(r) r.t_pred,   res);
lat_ms   = cellfun(@(r) r.lat_ms,   res);
ram_base = cellfun(@(r) r.ram_base, res);
ram_ent  = cellfun(@(r) r.ram_ent,  res);
ram_pred = cellfun(@(r) r.ram_pred, res);
hilos_w  = cellfun(@(r) r.hilos,    res);

fprintf('\n--- VALIDACION CRUZADA POR SUJETO (entrena con 9, prueba con 1) | movimiento = %s | H = %d muestras (%.1f ms) ---\n', p.movimiento, p.H, 1000*p.H/p.fs_hz);
fprintf('%8s | %8s %8s %10s %10s\n', 'Test', 'R', 'R2', 'RMSE', 'Fitness(%)');
for k = 1:n_sujetos
    fprintf('%8d | %8.4f %8.4f %10.4f %10.2f\n', k, R(k), R2(k), RMSE(k), Fitness(k));
end
fprintf('%8s | %8.4f %8.4f %10.4f %10.2f\n', 'Media', mean(R,'omitnan'), mean(R2,'omitnan'), mean(RMSE,'omitnan'), mean(Fitness,'omitnan'));
fprintf('%8s | %8.4f %8.4f %10.4f %10.2f\n', 'Desv', std(R,'omitnan'), std(R2,'omitnan'), std(RMSE,'omitnan'), std(Fitness,'omitnan'));

fprintf('\n--- RECURSOS POR FOLD ---\n');
fprintf('%8s | %10s %10s %10s %12s %10s %10s %10s %7s | %s\n', 'Test', 't_orden(s)', 't_ent(s)', 't_pred(s)', 'lat(ms/mst)', 'RAMbase', 'RAMent', 'RAMpred', 'Hilos', 'Orden de entrenamiento');
for k = 1:n_sujetos
    fprintf('%8d | %10.3f %10.2f %10.3f %12.4f %10.1f %10.1f %10.1f %7d | %s\n', k, t_orden(k), t_ent(k), t_pred(k), lat_ms(k), ram_base(k), ram_ent(k), ram_pred(k), hilos_w(k), mat2str(res{k}.orden));
end
fprintf('%8s | %10.3f %10.2f %10.3f %12.4f %10.1f %10.1f %10.1f\n', 'Media', mean(t_orden,'omitnan'), mean(t_ent,'omitnan'), mean(t_pred,'omitnan'), mean(lat_ms,'omitnan'), mean(ram_base,'omitnan'), mean(ram_ent,'omitnan'), mean(ram_pred,'omitnan'));

save(fullfile(base_dir, 'resultados_validacion_cruzada.mat'), 'res', 'p', 'R', 'R2', 'RMSE', 'Fitness', ...
    't_orden', 't_ent', 't_pred', 'lat_ms', 'ram_base', 'ram_ent', 'ram_pred', 'hilos_w', ...
    'n_workers_activos', 'hilos_cliente', 't_total');

fig_main = figure('Name','Validacion cruzada por sujeto','Color','w','Position',[40 40 1300 800]);
tg = uitabgroup(fig_main);

H = p.H;
for k = 1:n_sujetos
    r = res{k};
    if isempty(r.t)
        continue
    end
    txt_ent = strjoin(arrayfun(@num2str, r.orden, 'UniformOutput', false), ',');

    tb = nueva_tab(tg, sprintf('Test S%d', k));
    tl = tiledlayout(tb,3,3,'TileSpacing','compact','Padding','compact');
    title(tl, sprintf('Sujeto de prueba %d (orden de entrenamiento [%s]) | H = %d muestras (%.1f ms) | R = %.3f  R^2 = %.3f  RMSE = %.2f  Fitness = %.1f %%', ...
        k, txt_ent, H, 1000*H/p.fs_hz, r.R, r.R2, r.RMSE, r.Fitness), 'Color', c_txt);

    lim_y = [min([r.real r.pred]) max([r.real r.pred])];
    marg = 0.05*(lim_y(2)-lim_y(1));
    if marg == 0, marg = 1; end
    lim_y = lim_y + [-marg marg];

    ax1 = nexttile(tl, 1, [1 3]);
    plot(r.t, r.real, '-', 'Color', c_rojo, 'LineWidth', 1.3);
    ylabel('Angulo'); grid on; xlim([r.t(1) r.t(end)]); ylim(lim_y);
    title('Angulo real (sujeto de prueba)');

    ax2 = nexttile(tl, 4, [1 3]);
    plot(r.t, r.pred, '-', 'Color', c_azul, 'LineWidth', 1.3);
    ylabel('Angulo'); grid on; xlim([r.t(1) r.t(end)]); ylim(lim_y);
    title(sprintf('Angulo predicho (%d muestras antes)', H));

    ax3 = nexttile(tl, 7);
    plot(r.t, r.err, 'Color', c_morado, 'LineWidth', 1.0);
    xlabel('Tiempo (s)'); ylabel('Error'); grid on; xlim([r.t(1) r.t(end)]);
    title('Error (real - predicho)');
    linkaxes([ax1 ax2 ax3], 'x');

    nexttile(tl, 8);
    scatter(r.real, r.pred, 12, c_azul, 'filled', 'MarkerFaceAlpha', 0.5); hold on;
    lim = [min([r.real r.pred]) max([r.real r.pred])];
    plot(lim, lim, '--', 'Color', c_gris, 'LineWidth', 1.5);
    xlabel('Angulo real'); ylabel('Angulo predicho'); grid on; axis tight;
    title('Dispersion real vs predicho');

    nexttile(tl, 9);
    histogram(r.err, 30, 'FaceColor', c_teal, 'EdgeColor', 'w');
    xlabel('Error'); ylabel('Frecuencia'); grid on;
    title('Distribucion del error');
end

tb = nueva_tab(tg, 'Resumen');
tl = tiledlayout(tb,2,2,'TileSpacing','compact','Padding','compact');
title(tl, sprintf('Leave-one-subject-out | %s | prediccion a %d muestras (%.1f ms) | R^2 medio = %.3f, RMSE medio = %.2f, Fitness medio = %.1f %%', ...
    p.movimiento, H, 1000*H/p.fs_hz, mean(R2,'omitnan'), mean(RMSE,'omitnan'), mean(Fitness,'omitnan')), 'Color', c_txt);
metricas = {R, R2, Fitness, RMSE};
nombres  = {'R', 'R^2', 'Fitness (%)', 'RMSE'};
colores  = {c_teal, c_azul, c_verde, c_naranja};
for m = 1:4
    nexttile(tl);
    bar(1:n_sujetos, metricas{m}, 'FaceColor', colores{m}, 'EdgeColor', 'none'); hold on;
    yline(mean(metricas{m},'omitnan'), '--', 'Color', c_txt, 'LineWidth', 1.2);
    xlabel('Sujeto de prueba'); ylabel(nombres{m}); grid on; xticks(1:n_sujetos);
    title(sprintf('%s por sujeto de prueba (media = %.3f)', nombres{m}, mean(metricas{m},'omitnan')));
end

tb = nueva_tab(tg, 'Recursos');
tl = tiledlayout(tb,2,2,'TileSpacing','compact','Padding','compact');
title(tl, sprintf('Recursos | workers = %d | hilos por worker = %d | tiempo total = %.1f s', ...
    n_workers_activos, max(hilos_w), t_total), 'Color', c_txt);

nexttile(tl);
bar(1:n_sujetos, [t_orden(:) t_ent(:)], 'stacked');
xlabel('Sujeto de prueba'); ylabel('Tiempo (s)'); grid on; xticks(1:n_sujetos);
legend({'Orden Mahalanobis','Entrenamiento'}, 'Location', 'best');
title(sprintf('Tiempo de entrenamiento (media = %.2f s)', mean(t_ent+t_orden,'omitnan')));

nexttile(tl);
bar(1:n_sujetos, t_pred, 'FaceColor', c_azul, 'EdgeColor', 'none');
xlabel('Sujeto de prueba'); ylabel('Tiempo (s)'); grid on; xticks(1:n_sujetos);
title(sprintf('Tiempo de prediccion (media = %.3f s)', mean(t_pred,'omitnan')));

nexttile(tl);
bar(1:n_sujetos, lat_ms, 'FaceColor', c_morado, 'EdgeColor', 'none');
xlabel('Sujeto de prueba'); ylabel('ms / muestra'); grid on; xticks(1:n_sujetos);
title(sprintf('Latencia por muestra (media = %.4f ms)', mean(lat_ms,'omitnan')));

nexttile(tl);
bar(1:n_sujetos, [ram_ent(:) ram_pred(:)]);
xlabel('Sujeto de prueba'); ylabel('RAM del worker (MB)'); grid on; xticks(1:n_sujetos);
legend({'Entrenamiento','Ejecucion'}, 'Location', 'best');
title('Memoria RAM por fold');

tb = nueva_tab(tg, 'Tabla');
filas = [R(:) R2(:) RMSE(:) Fitness(:) t_orden(:) t_ent(:) t_pred(:) lat_ms(:) ram_base(:) ram_ent(:) ram_pred(:) hilos_w(:) n_train(:)];
resumen_m = [mean(filas,1,'omitnan'); std(filas,0,1,'omitnan')];
datos_tab = num2cell([filas; resumen_m]);
nombres_filas = [arrayfun(@(k) sprintf('Test S%d', k), 1:n_sujetos, 'UniformOutput', false), {'Media','Desv'}];
uitable(tb, 'Data', datos_tab, ...
    'ColumnName', {'R','R2','RMSE','Fitness (%)','t orden (s)','t entren (s)','t pred (s)','ms/muestra','RAM base (MB)','RAM entren (MB)','RAM pred (MB)','Hilos','Muestras train'}, ...
    'RowName', nombres_filas, 'Units', 'normalized', 'Position', [0.02 0.05 0.96 0.9], 'FontSize', 11);

drawnow;
end

function r = ejecutar_fold(s_test, n_sujetos, tr, te, p)
    r = struct('subj', s_test, 't', [], 'real', [], 'pred', [], 'err', [], ...
               'R', NaN, 'R2', NaN, 'RMSE', NaN, 'Fitness', NaN, ...
               'pct_fuera', NaN, 'n_train', 0, 'orden', [], ...
               't_orden', NaN, 't_ent', NaN, 't_pred', NaN, 'lat_ms', NaN, ...
               'ram_base', NaN, 'ram_ent', NaN, 'ram_pred', NaN, 'hilos', maxNumCompThreads);

    r.ram_base = mem_mb();
    ram_max_ent = r.ram_base;

    ids = setdiff(1:n_sujetos, s_test);

    t0 = tic;
    orden = orden_mahalanobis(ids, tr, p);
    r.t_orden = toc(t0);
    r.orden = orden;
    ids = orden;
    ns = numel(ids);

    t0 = tic;
    e1c = cell(1, ns);
    e2c = cell(1, ns);
    ac  = cell(1, ns);
    for k = 1:ns
        d = tr{ids(k)};
        n_use = floor(p.pct_ent/100 * numel(d.ang));
        e1c{k} = d.e1(1:n_use);
        e2c{k} = d.e2(1:n_use);
        ac{k}  = d.ang(1:n_use);
    end

    emg1 = vertcat(e1c{:});
    emg2 = vertcat(e2c{:});
    um1 = p.umbral_pct * std(emg1, 'omitnan');
    um2 = p.umbral_pct * std(emg2, 'omitnan');

    U_c = cell(1, ns);
    Y_c = cell(1, ns);
    for k = 1:ns
        [ie1, z1] = features_causales(e1c{k}, p.fs_hz, p.ventana_ms, um1);
        [ie2, z2] = features_causales(e2c{k}, p.fs_hz, p.ventana_ms, um2);
        U_c{k} = [ie1(:).'; z1(:).'; ie2(:).'; z2(:).'];
        Y_c{k} = ac{k}(:).';
    end
    lim_seg = [0 cumsum(cellfun(@(u) size(u,2), U_c))];
    U = [U_c{:}];
    Y = [Y_c{:}];

    [~, psU] = mapminmax(U, -1, 1);
    [~, psY] = mapminmax(Y, -1, 1);
    Un = mapminmax('apply', U, psU);
    Yn = mapminmax('apply', Y, psY);

    H = p.H;
    X_c  = cell(1, ns);
    Yo_c = cell(1, ns);
    for k = 1:ns
        rng_k = lim_seg(k)+1 : lim_seg(k+1);
        [X_c{k}, Yo_c{k}, ~] = construir_features(Un(:, rng_k), Yn(rng_k), p.nu, p.ny, H);
    end
    X_feat = [X_c{:}];
    Y_obj  = [Yo_c{:}];

    rng(s_test);
    net_h = fitnet(p.nh, 'trainlm');
    net_h.inputs{1}.processFcns  = {};
    net_h.outputs{2}.processFcns = {};
    net_h.divideFcn = 'dividetrain';
    net_h.trainParam.showWindow = false;
    net_h.trainParam.showCommandLine = false;

    if p.progresivo
        Xa = [];
        Ya = [];
        for k = 1:ns
            Xa = [Xa, X_c{k}];
            Ya = [Ya, Yo_c{k}];
            net_h = train(net_h, Xa, Ya);
            ram_max_ent = max(ram_max_ent, mem_mb());
        end
    else
        net_h = train(net_h, X_feat, Y_obj);
        ram_max_ent = max(ram_max_ent, mem_mb());
    end

    for it = 1:p.iter_cl
        X_cl = cell(1, ns);
        for k = 1:ns
            rng_k = lim_seg(k)+1 : lim_seg(k+1);
            [~, ~, Yh_k] = predecir_autorregresivo(net_h, Un(:, rng_k), Yn(rng_k), p.nu, p.ny, H, true);
            X_cl{k} = construir_features(Un(:, rng_k), Yh_k, p.nu, p.ny, H);
        end
        X_feat = [X_feat, X_cl{:}];
        Y_obj  = [Y_obj, Yo_c{:}];
        net_h = train(net_h, X_feat, Y_obj);
        ram_max_ent = max(ram_max_ent, mem_mb());
    end
    r.t_ent = toc(t0);
    r.ram_ent = ram_max_ent;
    r.n_train = size(X_feat,2);

    d = te{s_test};
    N_te = numel(d.ang);
    d_max = max(p.nu, p.ny);
    n_pred = N_te - H - d_max;
    if n_pred < 10
        return
    end

    t0 = tic;
    [ie1, z1] = features_causales(d.e1, p.fs_hz, p.ventana_ms, um1);
    [ie2, z2] = features_causales(d.e2, p.fs_hz, p.ventana_ms, um2);
    U_n = [ie1(:).'; z1(:).'; ie2(:).'; z2(:).'];
    Y_n = d.ang(:).';

    Un_n = mapminmax('apply', U_n, psU);
    pct_fuera = 100*mean(abs(Un_n(:)) > 1);
    if p.recortar_entradas
        Un_n = max(min(Un_n, 1), -1);
    end
    Yn_n = mapminmax('apply', Y_n, psY);

    Yp_n = predecir_autorregresivo(net_h, Un_n, Yn_n, p.nu, p.ny, H, p.recortar_salida);
    ang_pred = mapminmax('reverse', Yp_n, psY);
    r.t_pred = toc(t0);
    r.lat_ms = 1000 * r.t_pred / numel(Yp_n);
    r.ram_pred = max(ram_max_ent*0 + mem_mb(), r.ram_base);
    r.pct_fuera = pct_fuera;

    [~, Yo_n, idx_n] = construir_features(Un_n, Yn_n, p.nu, p.ny, H);
    ang_real = mapminmax('reverse', Yo_n, psY);
    err = ang_real - ang_pred;

    r.t    = (idx_n - 1) / p.fs_hz;
    r.real = ang_real;
    r.pred = ang_pred;
    r.err  = err;
    r.R    = corr_seguro(ang_real, ang_pred);
    r.R2   = r.R^2;
    r.RMSE = sqrt(mean(err.^2));
    den = norm(ang_real - mean(ang_real));
    if den == 0, den = 1; end
    r.Fitness = 100 * (1 - norm(err) / den);
end

function orden = orden_mahalanobis(ids, tr, p)
    ns = numel(ids);
    W = max(1, round(p.ventana_ms/1000*p.fs_hz));
    F = cell(1, ns);
    M = zeros(ns, 4);
    for k = 1:ns
        d = tr{ids(k)};
        n_use = floor(p.pct_ent/100 * numel(d.ang));
        [r1, m1] = rms_mav_ventanas(d.e1(1:n_use), W);
        [r2, m2] = rms_mav_ventanas(d.e2(1:n_use), W);
        F{k} = [r1 m1 r2 m2];
        M(k,:) = mean(F{k}, 1);
    end
    Fall = vertcat(F{:});
    Si = pinv(cov(Fall));
    D = zeros(ns);
    for i = 1:ns
        for j = 1:ns
            dl = M(i,:) - M(j,:);
            D(i,j) = sqrt(max(dl * Si * dl.', 0));
        end
    end
    [~, im] = min(sum(D, 2));
    [~, ord] = sort(D(im,:), 'ascend');
    ord(ord == im) = [];
    orden = ids([im ord]);
end

function [rms_v, mav_v] = rms_mav_ventanas(x, W)
    x = x(:);
    nw = floor(numel(x)/W);
    B = reshape(x(1:nw*W), W, nw);
    rms_v = sqrt(mean(B.^2, 1)).';
    mav_v = mean(abs(B), 1).';
end

function m = mem_mb()
    m = NaN;
    try
        if ispc
            s = memory;
            m = s.MemUsedMATLAB / 2^20;
        elseif isunix && ~ismac
            t = fileread('/proc/self/status');
            tok = regexp(t, 'VmRSS:\s+(\d+)\s+kB', 'tokens', 'once');
            m = str2double(tok{1}) / 1024;
        else
            [~, o] = system(sprintf('ps -o rss= -p %d', feature('getpid')));
            m = str2double(o) / 1024;
        end
    catch
    end
end

function d = cargar_datos(base_dir, n, tipo, mov)
    ruta = ruta_sujeto(base_dir, n, tipo, mov);
    if isempty(ruta)
        error('No se encontro %d_%s_%s_0.txt dentro de la carpeta "subject %d" en: %s', n, mov, tipo, n, base_dir);
    end
    m = readmatrix(ruta);
    if size(m,2) < 5
        error('Sujeto %d (%s): se esperaban 5 columnas y el archivo tiene %d.', n, tipo, size(m,2));
    end
    d.e1  = m(:,3);
    d.e2  = m(:,4);
    d.ang = m(:,5);
    if strcmp(tipo, 'train') && numel(d.ang) < 200
        error('Sujeto %d: muy pocas muestras de entrenamiento.', n);
    end
end

function tb = nueva_tab(tg, nombre)
    tb = uitab(tg, 'Title', nombre, 'BackgroundColor', 'w');
end

function ruta = ruta_sujeto(base_dir, n, tipo, mov)
    carpetas = {sprintf('subject %d',n), sprintf('Subject %d',n), ...
                sprintf('subject%d',n),  sprintf('Subject%d',n), sprintf('subject_%d',n)};
    archivo = sprintf('%d_%s_%s_0.txt', n, mov, tipo);
    ruta = '';
    for k = 1:numel(carpetas)
        pth = fullfile(base_dir, carpetas{k}, archivo);
        if isfile(pth)
            ruta = pth;
            return
        end
    end
    for k = 1:numel(carpetas)
        d = dir(fullfile(base_dir, carpetas{k}, sprintf('%d_%s_%s*.txt', n, mov, tipo)));
        if ~isempty(d)
            ruta = fullfile(d(1).folder, d(1).name);
            return
        end
    end
end

function [X, Yobj, idx_t] = construir_features(Un, Yn, nu, ny, H)
    n_in  = size(Un,1);
    N     = size(Un,2);
    d_max = max(nu, ny);
    ts    = (d_max+1):(N-H);
    X = zeros(n_in*nu + ny, numel(ts));
    for d = 0:nu-1
        X(d*n_in + (1:n_in), :) = Un(:, ts - d);
    end
    for d = 0:ny-1
        X(n_in*nu + d + 1, :) = Yn(ts - d);
    end
    Yobj  = Yn(ts + H);
    idx_t = ts + H;
end

function [Yp, Yp_raw, Yhat] = predecir_autorregresivo(net_h, Un, Yn, nu, ny, H, recortar)
    n_in  = size(Un,1);
    N     = size(Un,2);
    d_max = max(nu, ny);
    ts    = (d_max+1):(N-H);

    Yhat = zeros(1, N);
    Yhat(1:d_max+H) = Yn(1:d_max+H);

    Yp     = zeros(1, numel(ts));
    Yp_raw = zeros(1, numel(ts));
    for i = 1:numel(ts)
        t = ts(i);
        x = zeros(n_in*nu + ny, 1);
        for d = 0:nu-1
            x(d*n_in + (1:n_in)) = Un(:, t - d);
        end
        for d = 0:ny-1
            x(n_in*nu + d + 1) = Yhat(t - d);
        end
        y = net_h(x);
        Yp_raw(i) = y;
        if recortar
            y = max(min(y, 1), -1);
        end
        Yp(i)       = y;
        Yhat(t + H) = y;
    end
end

function [iemg, zc] = features_causales(x, fs, ventana_ms, umbral)
    x = x(:);
    n = length(x);
    W = max(1, round(ventana_ms/1000*fs));
    iemg = movsum(abs(x), [W-1 0]);
    dx = abs(diff(x));
    cruce = false(n,1);
    cruce(2:end) = (sign(x(2:end)) ~= sign(x(1:end-1))) & (dx > umbral);
    zc = movsum(double(cruce), [W-1 0]);
end

function r = corr_seguro(a, b)
    R = corrcoef(a(:), b(:));
    r = R(1,2);
end