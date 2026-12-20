% Estimación del ángulo del antebrazo H muestras adelante con ARMA + EMG + Random Forest.
% Validación leave-one-subject-out (LOSO), sin normalización, envolvente EMA.
%   Sesión 'pronsup': entrena y prueba con pronación-supinación.
%   Sesión 'flex'   : entrena y prueba con flexión-extensión.
% Los parámetros están en configuracion.m. Ver README.md.

clc;
clear;
close all;

raizProyecto = fileparts(mfilename('fullpath'));
if isempty(raizProyecto), raizProyecto = pwd; end
carpetaFunciones = fullfile(raizProyecto, 'funciones');
if ~isfolder(carpetaFunciones)
    error('No se encuentra la carpeta "funciones" junto a main_loso_arma_emg.m (%s).', carpetaFunciones);
end
addpath(genpath(carpetaFunciones));


%% 1. Configuración

cfg = configuracion();

if ~exist(cfg.carpetaSalida, 'dir'), mkdir(cfg.carpetaSalida); end

diary(fullfile(cfg.carpetaSalida, 'log_consola.txt'));
cleanupDiary = onCleanup(@() diary('off'));

tTotal = tic;
fprintf('Inicio: %s\n', datestr(now));


%% 2. Localizar y cargar los archivos (una unidad = un sujeto con un movimiento)

if isempty(cfg.carpetaDatos)
    cfg.carpetaDatos = uigetdir(pwd, ...
        'Seleccione la carpeta que contiene los archivos de los sujetos (se busca dentro de subcarpetas)');
    if isequal(cfg.carpetaDatos, 0)
        disp('Selección cancelada.');
        return;
    end
end

nS = numel(cfg.sujetos);
fprintf('Sujetos usados (%d): %s\n', nS, mat2str(cfg.sujetos));

movsUsados = cfg.movimientos(ismember(cfg.movimientos, cfg.sesiones));

U = struct('sujeto', {}, 'mov', {}, 'semilla', {}, 'rutaTrain', {}, 'rutaTest', {});
faltan = {};

for m = 1:numel(movsUsados)
    imov = find(strcmp(cfg.movimientos, movsUsados{m}));
    for n = 1:nS
        num = cfg.sujetos(n);
        rt = buscarArchivoSujeto(cfg.carpetaDatos, num, movsUsados{m}, 'train');
        re = buscarArchivoSujeto(cfg.carpetaDatos, num, movsUsados{m}, 'test');
        if isempty(rt), faltan{end+1} = sprintf('%d_%s_train_0.txt', num, movsUsados{m}); end %#ok<SAGROW>
        if isempty(re), faltan{end+1} = sprintf('%d_%s_test_0.txt',  num, movsUsados{m}); end %#ok<SAGROW>
        U(end+1) = struct('sujeto', num, 'mov', movsUsados{m}, ...
            'semilla', cfg.seed + num + 100 * (imov - 1), 'rutaTrain', rt, 'rutaTest', re); %#ok<SAGROW>
    end
end

if ~isempty(faltan)
    error('No se encontraron estos archivos dentro de %s:\n  %s', ...
        cfg.carpetaDatos, strjoin(faltan, '\n  '));
end

nU = numel(U);
raw = struct('trE1', {}, 'trE2', {}, 'trAng', {}, 'teE1', {}, 'teE2', {}, 'teAng', {});

for u = 1:nU
    [a, b, c] = leerCrudo(U(u).rutaTrain);
    [d, e, f] = leerCrudo(U(u).rutaTest);
    raw(u).trE1 = a;  raw(u).trE2 = b;  raw(u).trAng = c;
    raw(u).teE1 = d;  raw(u).teE2 = e;  raw(u).teAng = f;
    fprintf('Sujeto %2d | %-7s: train %6d muestras | test %6d muestras\n', U(u).sujeto, U(u).mov, numel(c), numel(f));

    if numel(c) < 2*cfg.W + cfg.H + 1 || numel(f) < cfg.W + cfg.H
        error('El sujeto %d (%s) tiene archivos demasiado cortos para W y H.', U(u).sujeto, U(u).mov);
    end
end


%% 3. Paralelismo

nTrabajadores = configurarPoolParalelo(cfg.nJobs);
fprintf('Trabajadores paralelos: %d\n', nTrabajadores);

% los trabajadores deben ver las mismas funciones que el cliente
try
    pctRunOnAll(sprintf('addpath(genpath(''%s''));', strrep(carpetaFunciones, '''', '''''')));
catch
end

try
    nucleos = feature('numcores');
catch
    nucleos = NaN;
end

hilosWorker = NaN;
try
    poolAct = gcp('nocreate');
    if ~isempty(poolAct)
        hilosWorker = fetchOutputs(parfeval(poolAct, @maxNumCompThreads, 1));
    end
catch
end

ctx = struct('nTrabajadores', nTrabajadores, 'tTotal', tTotal, 'nucleos', nucleos, 'hilosWorker', hilosWorker);


%% 4. Envolvente y sesiones

D = struct('trE1', {}, 'trE2', {}, 'trAng', {}, 'teE1', {}, 'teE2', {}, 'teAng', {});

for u = 1:nU
    D(u).trE1  = calcularEnvolvente(raw(u).trE1, cfg);
    D(u).trE2  = calcularEnvolvente(raw(u).trE2, cfg);
    D(u).trAng = raw(u).trAng;
    D(u).teE1  = calcularEnvolvente(raw(u).teE1, cfg);
    D(u).teE2  = calcularEnvolvente(raw(u).teE2, cfg);
    D(u).teAng = raw(u).teAng;
end

fprintf('Envolvente: %s\n', textoEnvolvente(cfg));
fprintf('Sin normalización de entradas ni de salida.\n');

% caché de coeficientes ARMA por archivo (se recalcula si cambia el orden)
firma = struct('W', cfg.W, 'H', cfg.H, 'paso', cfg.paso, ...
    'bloques', cfg.bloquesPorSujeto, 'nivel', cfg.nivelObjetivo, 'seed', cfg.seed, ...
    'emaFc', cfg.emaFcHz, 'metodoAR', cfg.metodoAR, ...
    'sujetos', [U.sujeto], 'movs', strjoin({U.mov}, ','), ...
    'nTrain', arrayfun(@(s) numel(s.trAng), D), 'nTest', arrayfun(@(s) numel(s.teAng), D));

archivoCache = fullfile(cfg.carpetaSalida, 'cache.mat');
cacheSuj   = cell(nU, 1);
ordenCache = cell(nU, 1);
cc         = cell(nU, 1);    % tiempos de ARMA de esta corrida

if cfg.usarCache && isfile(archivoCache)
    try
        S = load(archivoCache, 'cacheSuj', 'ordenCache', 'firma');
        if isequal(S.firma, firma)
            cacheSuj = S.cacheSuj;
            ordenCache = S.ordenCache;
            fprintf('Caché encontrada: %d/%d archivos ya calculados.\n', sum(~cellfun(@isempty, cacheSuj)), nU);
        else
            fprintf('La caché existente es de otra configuración; se recalcula.\n');
        end
    catch
        fprintf('No se pudo leer la caché; se recalcula.\n');
    end
end

cacheInfo = struct('archivo', archivoCache, 'firma', firma);

nSes = numel(cfg.sesiones);
ordenSes = cell(1, nSes);
comparacion = cell(0, 7);
figsAbrir = {};

for isn = 1:nSes

    [out, cacheSuj, ordenCache, cc] = correrSesion(cfg.sesiones{isn}, U, D, cacheSuj, ordenCache, cc, cfg, ctx, cacheInfo);

    ordenSes{isn} = out.orden;
    figsAbrir{end+1} = out.fig; %#ok<SAGROW>
    comparacion = [comparacion; out.filasComparacion]; %#ok<AGROW>

end


%% 5. Comparación entre sesiones

if ~isempty(comparacion)

    encCmp = {'Sesión', 'R', 'R^2 (1-SSres/SStot)', 'RMSE', 'Fitness (%)', 'MAE', 'Lag (muestras)'};
    filasCmp = cell(size(comparacion, 1), numel(encCmp));

    for i = 1:size(comparacion, 1)
        filasCmp(i, :) = {comparacion{i, 1}, fmtN(comparacion{i, 2}, '%.4f'), fmtN(comparacion{i, 3}, '%.4f'), ...
            fmtN(comparacion{i, 4}, '%.2f'), fmtN(comparacion{i, 5}, '%.2f'), ...
            fmtN(comparacion{i, 6}, '%.2f'), fmtN(comparacion{i, 7}, '%.1f')};
    end

    imprimirTabla('COMPARACIÓN ENTRE SESIONES (media de los sujetos de prueba)', encCmp, filasCmp, []);

    tablaCmp = cell2table(comparacion, 'VariableNames', {'Sesion','R','R2','RMSE','Fitness_pct','MAE','Lag_muestras'});
    writetable(tablaCmp, fullfile(cfg.carpetaSalida, 'comparacion_sesiones.csv'));

end

encOrd = {'Sesión', 'EMG1 (p,q)', 'EMG2 (p,q)', 'Ángulo (p,q)'};
filasOrd = cell(0, numel(encOrd));
for isn = 1:nSes
    o = ordenSes{isn};
    if isempty(o), continue; end
    filasOrd(end+1, :) = {cfg.sesiones{isn}, sprintf('(%d,%d)', o(1,1), o(1,2)), ...
        sprintf('(%d,%d)', o(2,1), o(2,2)), sprintf('(%d,%d)', o(3,1), o(3,2))}; %#ok<SAGROW>
end
if ~isempty(filasOrd)
    imprimirTabla('ORDEN ARMA USADO EN CADA SESIÓN (p = orden AR, q = orden MA)', encOrd, filasOrd, []);
end

fprintf('\nNota: R es la correlación de Pearson; R^2 = 1 - SSres/SStot (castiga desplazamientos y errores de escala);\n');
fprintf('Fitness = 100*(1 - ||real-est|| / ||real-media(real)||). RMSE y MAE están en las unidades del ángulo.\n');
fprintf('Lag > 0: la curva estimada va retrasada respecto a la real.\n');

save(fullfile(cfg.carpetaSalida, 'resultados_final.mat'), 'cfg', 'ordenSes', 'comparacion');

fprintf('\nTiempo total: %.1f min\n', toc(tTotal)/60);
fprintf('Resultados en: %s\n', fullfile(pwd, cfg.carpetaSalida));
fprintf('Fin: %s\n', datestr(now));

if cfg.mostrarFiguras
    for i = 1:numel(figsAbrir)
        if isgraphics(figsAbrir{i})
            set(figsAbrir{i}, 'Visible', 'on');
        end
    end
    drawnow;
    fprintf('Se dejaron %d ventanas abiertas, una por sesión (también guardadas como .fig en la carpeta de cada sesión).\n', ...
        numel(figsAbrir));
end
