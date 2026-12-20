function [out, cacheSuj, ordenCache, cc] = correrSesion(sesion, U, D, cacheSuj, ordenCache, cc, cfg, ctx, cacheInfo)
% Una sesión: rondas LOSO, modelo final, tablas, CSV y una ventana con pestañas.

    nModos = numel(cfg.modos);
    modo = cfg.modos{1};

    switch sesion
        case 'pronsup'
            titSes = 'SESIÓN 1 | Pronación-supinación: entrena y prueba con pronación-supinación';
        case 'flex'
            titSes = 'SESIÓN 2 | Flexión-extensión: entrena y prueba con flexión-extensión';
        otherwise
            error('Sesión desconocida: %s', sesion);
    end

    idxSes = find(strcmp({U.mov}, sesion));
    sujSes = cfg.sujetos(ismember(cfg.sujetos, [U(idxSes).sujeto]));
    nS = numel(sujSes);

    carpeta = fullfile(cfg.carpetaSalida, sesion);
    carpetaFig = fullfile(carpeta, 'figuras');
    if ~exist(carpetaFig, 'dir'), mkdir(carpetaFig); end

    % Orden ARMA de la sesión
    orden = resolverOrden(cfg.orden, D(idxSes), cfg, sprintf('sesión %s', sesion));

    fprintf('Orden ARMA (sesión %s): EMG1 (%d,0,%d) | EMG2 (%d,0,%d) | Ángulo (%d,0,%d)\n', sesion, ...
        orden(1,1), orden(1,2), orden(2,1), orden(2,2), orden(3,1), orden(3,2));

    if orden(3,1) == 0 && orden(3,2) == 0
        error('El ángulo no tiene coeficientes AR/MA.');
    end

    % Coeficientes ARMA (se reutilizan si el orden no cambió)
    for u = idxSes

        if ~isempty(cacheSuj{u}) && isequal(ordenCache{u}, orden)
            continue;
        end

        tS = tic;
        fprintf('\nCalculando coeficientes ARMA de %s...\n', rotuloUnidad(U(u)));

        cacheSuj{u} = calcularCacheSujeto(U(u).semilla, D(u), orden, cfg, rotuloUnidad(U(u))); %#ok<AGROW>
        ordenCache{u} = orden; %#ok<AGROW>
        cc{u} = struct('segTr', cacheSuj{u}.segTr, 'segTe', cacheSuj{u}.segTe); %#ok<AGROW>

        if cfg.usarCache
            firma = cacheInfo.firma; %#ok<NASGU>
            save(cacheInfo.archivo, 'cacheSuj', 'ordenCache', 'firma');
        end

        fprintf('%s listo en %.1f min | bloques train válidos: %d/%d | bloques test con ARMA: %d/%d | transcurrido total %.1f min\n', ...
            rotuloUnidad(U(u)), toc(tS)/60, sum(cacheSuj{u}.tr.ok), numel(cacheSuj{u}.tr.ok), ...
            sum(cacheSuj{u}.te.ok), numel(cacheSuj{u}.te.ok), toc(ctx.tTotal)/60);

    end

    horizonteMs = 1000 * cfg.H / cfg.Fs;
    presupuestoMs = 1000 / cfg.Fs;
    nArchTrain = numel(idxSes) - 1;       % archivos train por ronda

    filasParam = tablaParametros(cfg, orden, titSes, sesion, nArchTrain, ctx.nTrabajadores);
    txtCorto = textoCorto(cfg, orden, sesion, nArchTrain);

    fprintf('\n\n############################################################\n');
    fprintf('%s\n', titSes);
    fprintf('############################################################\n');
    imprimirTabla(sprintf('PARÁMETROS DE LA SESIÓN (%s)', sesion), {'Parámetro', 'Valor'}, filasParam, []);

    % Rondas leave-one-subject-out
    fprintf('\nRONDAS LEAVE-ONE-SUBJECT-OUT | sesión %s\n', sesion);

    items = struct('res', {}, 'ronda', {}, 'sujeto', {}, 'mov', {}, 'rotulo', {}, 'unidad', {}, 'idTrain', {});
    latFold = cell(nS, 1);

    for k = 1:nS

        sid = sujSes(k);
        idTest  = idxSes([U(idxSes).sujeto] == sid);
        idTrain = idxSes([U(idxSes).sujeto] ~= sid);

        try
            [resK, ultimoK] = ejecutarRonda(idTrain, idTest, cacheSuj, D, orden, cfg, sid);
        catch ME
            warning('La ronda %d (sujeto %d, sesión %s) falló: %s', k, sid, sesion, ME.message);
            continue;
        end

        lat = cell(1, nModos);
        for m = 1:nModos
            try
                lat{m} = medirLatencia(ultimoK, D(idTest(1)), orden, cfg, cfg.modos{m});
            catch ME
                warning('No se pudo medir la latencia (ronda %d, modo %s): %s', k, cfg.modos{m}, ME.message);
            end
        end
        latFold{k} = lat;

        for j = 1:numel(idTest)

            u = idTest(j);

            rot = sprintf('%d', sid);

            it = struct('res', resK{j}, 'ronda', k, 'sujeto', sid, 'mov', U(u).mov, 'rotulo', rot, ...
                'unidad', u, 'idTrain', idTrain);
            items(end+1) = it; %#ok<AGROW>

            mm = resK{j}.modos.(modo);
            fprintf('Ronda %2d/%d | prueba = sujeto %2d (%s) | R = %.3f  R^2 (=R*R) = %.3f  RMSE = %.2f  Fitness = %.1f%% | entrenar %.1f s\n', ...
                k, nS, sid, U(u).mov, mm.corr, mm.R2corr, mm.RMSE, mm.fitness, resK{j}.segEntrena);

            % respaldo en PNG y .fig
            figTmp = figure('Visible', 'off', 'Color', 'w', 'Position', [50 50 1400 700]);
            graficarSujeto(figTmp, resK{j}, rot, titSes, cfg, txtCorto);
            guardarFigura(figTmp, carpetaFig, sprintf('sujeto_%s', rot));
            close(figTmp);

        end

        save(fullfile(carpeta, 'resultados.mat'), 'items', 'cfg', 'orden');

    end

    nI = numel(items);

    if nI == 0
        error('Ninguna ronda de la sesión %s terminó correctamente.', sesion);
    end

    rot = {items.rotulo};

    % CSV completos
    filas = cell(0, 14);

    for i = 1:nI
        r = items(i).res;
        for m = 1:nModos
            mm = r.modos.(cfg.modos{m});
            filas(end+1, :) = {sesion, cfg.modos{m}, items(i).sujeto, items(i).mov, r.N, mm.R2, mm.R2corr, ...
                mm.RMSE, mm.MAE, mm.NRMSE, mm.corr, mm.fitness, mm.lag, r.segundos}; %#ok<AGROW>
        end
        filas(end+1, :) = {sesion, 'persistencia', items(i).sujeto, items(i).mov, r.N, r.pers.R2, r.pers.R2corr, ...
            r.pers.RMSE, r.pers.MAE, r.pers.NRMSE, r.pers.corr, r.pers.fitness, r.pers.lag, r.segundos}; %#ok<AGROW>
    end

    tablaTotal = cell2table(filas, 'VariableNames', {'Sesion','Modo','Sujeto','Movimiento','Muestras', ...
        'R2','R2_corr_cuadrada','RMSE','MAE','NRMSE_pct','Correlacion','Fitness_pct','Lag_muestras','Segundos_ronda'});

    writetable(tablaTotal, fullfile(carpeta, 'tabla_por_sujeto.csv'));

    modosTabla = [cfg.modos, {'persistencia'}];

    resumen = cell(0, 10);
    filasComparacion = cell(0, 7);

    for m = 1:numel(modosTabla)

        sel = strcmp(tablaTotal.Modo, modosTabla{m});
        if ~any(sel), continue; end

        fila = [mean(tablaTotal.R2(sel), 'omitnan'), mean(tablaTotal.Correlacion(sel), 'omitnan'), ...
            mean(tablaTotal.RMSE(sel), 'omitnan'), mean(tablaTotal.Fitness_pct(sel), 'omitnan'), ...
            mean(tablaTotal.R2_corr_cuadrada(sel), 'omitnan'), mean(tablaTotal.MAE(sel), 'omitnan'), ...
            mean(tablaTotal.NRMSE_pct(sel), 'omitnan'), mean(tablaTotal.Lag_muestras(sel), 'omitnan')];

        resumen(end+1, :) = [{sesion, modosTabla{m}}, num2cell(fila)]; %#ok<AGROW>

        if strcmp(modosTabla{m}, modo)
            filasComparacion(end+1, :) = {sesion, fila(2), fila(1), fila(3), fila(4), fila(6), fila(8)}; %#ok<AGROW>
        end

    end

    tablaResumen = cell2table(resumen, 'VariableNames', {'Sesion','Modo','R2','Correlacion', ...
        'RMSE','Fitness_pct','R2_corr_cuadrada','MAE','NRMSE_pct','Lag_muestras'});

    writetable(tablaResumen, fullfile(carpeta, 'tabla_resumen.csv'));

    % Vectores por prueba
    z = NaN(nI, 1);
    R2c = z; Rr = z; R2 = z; RMSEv = z; FIT = z; MAEv = z; LAG = z;
    segBos = z; segArmaTr = z; segEntTot = z; segArmaTe = z; segMod = z; segPred = z; Nmu = z; ramMB = z;
    latA = z; latM = z; latT = z; latP95 = z; latMax = z; memMod = z; ramB = z; ramE = z; ramP = z;
    latC = z; latRef = z; difBos = z; usoRap = false;

    for i = 1:nI

        r = items(i).res;
        mm = r.modos.(modo);

        Rr(i) = mm.corr;  R2c(i) = mm.R2corr;  R2(i) = mm.R2;  RMSEv(i) = mm.RMSE;  FIT(i) = mm.fitness;
        MAEv(i) = mm.MAE; LAG(i) = mm.lag;

        segBos(i) = r.segEntrena;  segMod(i) = r.segPrueba;  Nmu(i) = r.N;  ramMB(i) = r.memoriaMB;
        ramB(i) = r.ramBase;  ramE(i) = r.ramEnt;  ramP(i) = r.ramPred;

        if ~isempty(cc) && all(cellfun(@isstruct, cc(items(i).idTrain)))
            segArmaTr(i) = sum(cellfun(@(c) c.segTr, cc(items(i).idTrain)));
            segEntTot(i) = segBos(i) + segArmaTr(i);
        end

        if ~isempty(cc) && isstruct(cc{items(i).unidad})
            segArmaTe(i) = cc{items(i).unidad}.segTe;
            segPred(i) = segArmaTe(i) + segMod(i);
        end

        Lf = latFold{items(i).ronda};
        if ~isempty(Lf) && ~isempty(Lf{1})
            Lk = Lf{1};
            latA(i) = Lk.mediana(1);  latM(i) = Lk.mediana(2);  latT(i) = Lk.mediana(4);
            latC(i) = Lk.mediana(5);  latRef(i) = Lk.mediana(6);
            difBos(i) = Lk.difBosque; usoRap = usoRap || Lk.usaRapido;
            latP95(i) = Lk.p95(4);    latMax(i) = Lk.maximo(4); memMod(i) = Lk.memoriaMB;
        end

    end

    % Tabla de recursos por ronda (CSV)
    filasRec = cell(0, 7);
    for i = 1:nI
        if isnan(latT(i)), continue; end
        filasRec(end+1, :) = {sesion, items(i).sujeto, items(i).mov, ramMB(i), memMod(i), segBos(i), latT(i)}; %#ok<AGROW>
    end
    if ~isempty(filasRec)
        writetable(cell2table(filasRec, 'VariableNames', {'Sesion','Sujeto_prueba','Movimiento', ...
            'RAM_MATLAB_MB','Modelos_MB','Entrenar_s','Prediccion_mediana_ms'}), ...
            fullfile(carpeta, 'tabla_recursos_por_fold.csv'));
    end

    % Modelo final con todos los archivos de la sesión
    modeloFinal = [];
    try
        rng(cfg.seed + 5000);
        Mfin = entrenarModelos(idxSes, cacheSuj, D, orden, cfg);

        archivoModelo = fullfile(carpeta, 'modelo_final.mat');
        infoModelo = struct('sesion', sesion, 'envolvente', 'ema', 'orden', orden, 'cfg', cfg, ...
            'fecha', datestr(now), 'nSujetos', nS);

        save(archivoModelo, 'Mfin', 'infoModelo', '-v7.3');

        dm = dir(archivoModelo);

        S = load(archivoModelo, 'Mfin');
        k0 = idxSes(1);
        e0 = estimarConModelo(Mfin,   cacheSuj{k0}.te, D(k0), orden, cfg);
        e1 = estimarConModelo(S.Mfin, cacheSuj{k0}.te, D(k0), orden, cfg);

        difMax = 0;
        for m = 1:nModos
            difMax = max(difMax, max(abs(e0.(cfg.modos{m}) - e1.(cfg.modos{m})), [], 'omitnan'));
        end

        modeloFinal = struct('archivo', archivoModelo, 'MB', dm.bytes / 1e6, ...
            'segEntrena', Mfin.segEntrena, 'filas', Mfin.filas, 'difMax', difMax);

        fprintf('\nMODELO FINAL de la sesión %s (%d sujetos, %d filas) entrenado en %.1f s y guardado en:\n  %s  (%.1f MB)\n', ...
            sesion, nS, Mfin.filas, Mfin.segEntrena, archivoModelo, dm.bytes / 1e6);
        fprintf('Comprobación de guardado: máxima diferencia entre el modelo en memoria y el cargado de disco = %g\n', difMax);
        clear Mfin S e0 e1
    catch ME
        warning('No se pudo entrenar o guardar el modelo final (%s): %s', sesion, ME.message);
    end

    % Tablas
    fprintf('\n\n############################################################\n');
    fprintf('RESULTADOS FINALES | %s | modo %s\n', sesion, cfg.etiquetas{1});
    fprintf('Predicción a %d muestras = %.1f ms hacia adelante (Fs = %d Hz). El ángulo real NO se usa al estimar.\n', ...
        cfg.H, horizonteMs, cfg.Fs);
    fprintf('############################################################\n');

    % Tabla A
    encA = {'Prueba (sujeto)', 'R', 'R^2 (=R*R)', 'R^2 (1-SSres/SStot)', 'RMSE', 'Fitness (%)', 'MAE', 'Lag (muestras)'};
    metA = {Rr, '%.4f'; R2c, '%.4f'; R2, '%.4f'; RMSEv, '%.2f'; FIT, '%.2f'; MAEv, '%.2f'; LAG, '%.1f'};
    filasA = cell(nI, numel(encA));
    for i = 1:nI
        filasA(i, :) = {rot{i}, fmtN(Rr(i), '%.4f'), fmtN(R2c(i), '%.4f'), fmtN(R2(i), '%.4f'), ...
            fmtN(RMSEv(i), '%.2f'), fmtN(FIT(i), '%.2f'), fmtN(MAEv(i), '%.2f'), fmtN(LAG(i), '%.0f')};
    end
    todos = true(nI, 1);
    filasA = [filasA; filaAgregada('Media', todos, metA, @(x) mean(x, 'omitnan')); ...
                      filaAgregada('Desv. est.', todos, metA, @(x) std(x, 'omitnan'))];
    imprimirTabla('TABLA A. Qué tan bien estima (la prueba es de un sujeto que el modelo nunca vio)', encA, filasA, nI + 1);
    fprintf('   "R^2 (=R*R)" es el que usa el código de tu compañero; "R^2 (1-SSres/SStot)" también castiga desplazamientos y errores de escala.\n');

    % Tabla B
    encB = {'Prueba (sujeto)', 'Bosque (s)', 'ARMA entren. (s)', 'ENTRENAMIENTO (s)', ...
        'ARMA prueba (s)', 'Modelo prueba (s)', 'PREDECIR SEÑAL (s)', 'Muestras'};
    filasB = cell(nI, numel(encB));
    for i = 1:nI
        filasB(i, :) = {rot{i}, fmtN(segBos(i), '%.1f'), fmtN(segArmaTr(i), '%.1f'), ...
            fmtN(segEntTot(i), '%.1f'), fmtN(segArmaTe(i), '%.1f'), fmtN(segMod(i), '%.1f'), ...
            fmtN(segPred(i), '%.1f'), fmtN(Nmu(i), '%.0f')};
    end
    filasB(nI + 1, :) = {'Media', fmtN(mean(segBos, 'omitnan'), '%.1f'), fmtN(mean(segArmaTr, 'omitnan'), '%.1f'), ...
        fmtN(mean(segEntTot, 'omitnan'), '%.1f'), fmtN(mean(segArmaTe, 'omitnan'), '%.1f'), ...
        fmtN(mean(segMod, 'omitnan'), '%.1f'), fmtN(mean(segPred, 'omitnan'), '%.1f'), fmtN(mean(Nmu, 'omitnan'), '%.0f')};
    imprimirTabla('TABLA B. Tiempos por ronda (ENTRENAMIENTO = ARMA de los archivos de entrenamiento + bosque; PREDECIR SEÑAL = ARMA + modelo sobre el archivo de prueba)', ...
        encB, filasB, nI + 1);
    fprintf('   Tiempos medidos con %d trabajadores en paralelo (tiempo real de reloj). "-" = venía de caché.\n', ctx.nTrabajadores);

    % Tabla C
    encC = {'Prueba (sujeto)', 'ARMA (ms)', 'Caract. (ms)', 'Árboles (ms)', 'UNA PREDICCION (ms)', ...
        'p95 (ms)', 'Máx (ms)', 'Antes: árboles con predict (ms)', 'Modelo en RAM (MB)'};
    filasC = cell(nI, numel(encC));
    for i = 1:nI
        filasC(i, :) = {rot{i}, fmtN(latA(i), '%.2f'), fmtN(latC(i), '%.2f'), fmtN(latM(i), '%.2f'), ...
            fmtN(latT(i), '%.2f'), fmtN(latP95(i), '%.2f'), fmtN(latMax(i), '%.2f'), fmtN(latRef(i), '%.2f'), ...
            fmtN(memMod(i), '%.1f')};
    end
    filasC(nI + 1, :) = {'Media', fmtN(mean(latA, 'omitnan'), '%.2f'), fmtN(mean(latC, 'omitnan'), '%.2f'), ...
        fmtN(mean(latM, 'omitnan'), '%.2f'), fmtN(mean(latT, 'omitnan'), '%.2f'), ...
        fmtN(mean(latP95, 'omitnan'), '%.2f'), fmtN(mean(latMax, 'omitnan'), '%.2f'), ...
        fmtN(mean(latRef, 'omitnan'), '%.2f'), fmtN(mean(memMod, 'omitnan'), '%.1f')};
    imprimirTabla(sprintf('TABLA C. Cuánto tarda UNA predicción (1 núcleo, mediana de %d bloques por ronda)', cfg.nBloquesLatencia), ...
        encC, filasC, nI + 1);
    fprintf('   UNA PREDICCION = ARMA + Caract. + Árboles. Coeficientes AR: %s. Árboles: %s.\n', cfg.metodoAR, ...
        ternario(usoRap, 'recorrido rápido propio', 'predict() de MATLAB'));
    if usoRap
        fprintf('   Comprobación: el recorrido rápido y predict() difieren como máximo en %.2e grados (se exige < 1e-6).\n', max(difBos, [], 'omitnan'));
    end

    latMedia = mean(latT, 'omitnan');
    fprintf('   Horizonte: %.1f ms | Presupuesto para predecir en cada muestra: %.2f ms\n', horizonteMs, presupuestoMs);
    if isfinite(latMedia)
        fprintf('   Una predicción tarda %.1f ms = %.1f veces el presupuesto por muestra y %.1f veces el horizonte.\n', ...
            latMedia, latMedia / presupuestoMs, latMedia / horizonteMs);
        if latMedia < horizonteMs
            fprintf('   -> El resultado llega ANTES del instante predicho.\n');
        else
            fprintf('   -> El resultado llegaría DESPUÉS del instante predicho: así no sirve en línea (hay que acelerar el ARMA y el modelo).\n');
        end
    end

    % Tabla D (memoria)
    encM = {'Prueba (sujeto)', 'RAM antes (MB)', 'RAM entrenando (MB)', 'RAM prediciendo (MB)', 'Modelo (MB)'};
    filasM = cell(nI, numel(encM));
    for i = 1:nI
        filasM(i, :) = {rot{i}, fmtN(ramB(i), '%.0f'), fmtN(ramE(i), '%.0f'), fmtN(ramP(i), '%.0f'), fmtN(memMod(i), '%.1f')};
    end
    filasM(nI + 1, :) = {'Media', fmtN(mean(ramB, 'omitnan'), '%.0f'), fmtN(mean(ramE, 'omitnan'), '%.0f'), ...
        fmtN(mean(ramP, 'omitnan'), '%.0f'), fmtN(mean(memMod, 'omitnan'), '%.1f')};
    imprimirTabla('TABLA D. Memoria RAM por ronda (proceso principal de MATLAB; no incluye a los trabajadores)', encM, filasM, nI + 1);

    % Tabla E (recursos)
    if isfinite(max(ramMB))
        txtRam = sprintf('%.0f MB (solo el proceso principal)', max(ramMB));
    else
        txtRam = 'n/d (solo se puede leer en Windows)';
    end

    txtFinal = '-'; txtFinalMB = '-';
    if ~isempty(modeloFinal)
        txtFinal = sprintf('%.1f s', modeloFinal.segEntrena);
        txtFinalMB = sprintf('%.1f MB', modeloFinal.MB);
    end

    encR = {'Recurso', 'Valor'};
    filasR = {
        'Trabajadores paralelos (procesos)', sprintf('%d', ctx.nTrabajadores);
        'Hilos de cómputo por trabajador', fmtN(ctx.hilosWorker, '%.0f');
        'Hilos del proceso principal de MATLAB', sprintf('%d', maxNumCompThreads);
        'Núcleos físicos del equipo', fmtN(ctx.nucleos, '%.0f');
        'RAM de MATLAB (pico entre rondas)', txtRam;
        'Modelo en memoria', fmtN(mean(memMod, 'omitnan'), '%.1f MB');
        sprintf('Modelo final (%d sujetos): entrenado en', nS), txtFinal;
        'Modelo final: archivo en disco', txtFinalMB;
        'Tiempo transcurrido de toda la corrida', sprintf('%.1f min (%.0f s)', toc(ctx.tTotal)/60, toc(ctx.tTotal))};
    imprimirTabla('TABLA E. Recursos usados', encR, filasR, []);

    % Tabla F (resumen para comparar)
    encF = {'Métrica', 'Media', 'Desv. est.', 'Mín', 'Máx'};
    filasF = [ ...
        filaEstad('R (correlación)', Rr, '%.4f'); ...
        filaEstad('R^2 (=R*R, como el código de tu compañero)', R2c, '%.4f'); ...
        filaEstad('R^2 (1-SSres/SStot)', R2, '%.4f'); ...
        filaEstad('RMSE', RMSEv, '%.2f'); ...
        filaEstad('Fitness (%)', FIT, '%.2f'); ...
        filaEstad('Tiempo de entrenamiento (s)', segEntTot, '%.1f'); ...
        filaEstad('Tiempo de predecir la señal (s)', segPred, '%.1f'); ...
        filaEstad('Latencia por muestra (ms)', latT, '%.2f')];
    imprimirTabla(sprintf('TABLA F. RESUMEN PARA COMPARAR (%d pruebas)', nI), encF, filasF, []);

    guardarTablaCSV(carpeta, 'tabla_parametros', {'Parametro', 'Valor'}, filasParam);
    guardarTablaCSV(carpeta, 'tablaA_metricas', encA, filasA);
    guardarTablaCSV(carpeta, 'tablaB_tiempos', encB, filasB);
    guardarTablaCSV(carpeta, 'tablaC_prediccion', encC, filasC);
    guardarTablaCSV(carpeta, 'tablaD_memoria', encM, filasM);
    guardarTablaCSV(carpeta, 'tablaE_recursos', encR, filasR);
    guardarTablaCSV(carpeta, 'tablaF_resumen', encF, filasF);

    % Ventana de la sesión (una sola, con pestañas)
    datosBar = {Rr, 'R'; R2c, 'R^2 (=R*R)'; RMSEv, 'RMSE'; FIT, 'Fitness (%)'; ...
        segEntTot, 'Tiempo de entrenamiento (s)'; segPred, 'Tiempo de predecir la señal (s)'; latT, 'Latencia por muestra (ms)'};

    paleta = [0.13 0.47 0.85; 0.95 0.55 0.10];
    cdat = repmat(paleta(strcmp(cfg.movimientos, sesion), :), nI, 1);

    txtRec = { ...
        'RECURSOS', ...
        sprintf('workers = %d', ctx.nTrabajadores), ...
        sprintf('hilos por worker = %s', fmtN(ctx.hilosWorker, '%.0f')), ...
        sprintf('modelo en RAM = %.1f MB', mean(memMod, 'omitnan')), ...
        sprintf('una predicción = %.1f ms', latMedia), ...
        sprintf('horizonte = %.1f ms', horizonteMs)};

    tituloResumen = sprintf('%s | H = %d muestras (%.1f ms) | R medio = %.3f, R^2 (=R*R) medio = %.3f, RMSE medio = %.2f, Fitness medio = %.1f %%', ...
        sesion, cfg.H, horizonteMs, mean(Rr, 'omitnan'), mean(R2c, 'omitnan'), mean(RMSEv, 'omitnan'), mean(FIT, 'omitnan'));

    % PNG del resumen (figura aparte)
    figTmp = figure('Visible', 'off', 'Color', 'w', 'Position', [30 30 1600 800]);
    dibujarResumen(figTmp, datosBar, rot, cdat, tituloResumen, txtRec);
    guardarFigura(figTmp, carpetaFig, sprintf('resumen_%s', sesion));
    close(figTmp);

    fig = figure('Visible', 'off', 'Color', 'w', 'Position', [20 20 1650 900], ...
        'Name', titSes, 'NumberTitle', 'off');

    tg = uitabgroup(fig, 'Units', 'normalized', 'Position', [0 0 1 1]);

    tabP = uitab(tg, 'Title', 'Parámetros');
    tabR = uitab(tg, 'Title', 'Resumen (gráficas)');
    tabT = uitab(tg, 'Title', 'Tablas');
    tabS = uitab(tg, 'Title', 'Sujetos (real vs estimado)');

    tablaEnTab(tabP, titSes, {'Parámetro', 'Valor'}, filasParam, [0.30 0.70]);

    dibujarResumen(tabR, datosBar, rot, cdat, tituloResumen, txtRec);

    tgT = uitabgroup(tabT, 'Units', 'normalized', 'Position', [0 0 1 1]);
    tablaEnTab(uitab(tgT, 'Title', 'A Métricas'),   'Tabla A - métricas por prueba', encA, filasA, []);
    tablaEnTab(uitab(tgT, 'Title', 'B Tiempos'),    'Tabla B - tiempos por ronda', encB, filasB, []);
    tablaEnTab(uitab(tgT, 'Title', 'C Predicción'), 'Tabla C - una predicción', encC, filasC, []);
    tablaEnTab(uitab(tgT, 'Title', 'D Memoria'),    'Tabla D - memoria RAM por ronda', encM, filasM, []);
    tablaEnTab(uitab(tgT, 'Title', 'E Recursos'),   'Tabla E - recursos usados', encR, filasR, [0.35 0.65]);
    tablaEnTab(uitab(tgT, 'Title', 'F Resumen'),    'Tabla F - resumen para comparar', encF, filasF, []);

    tgS = uitabgroup(tabS, 'Units', 'normalized', 'Position', [0 0 1 1]);
    for i = 1:nI
        tabi = uitab(tgS, 'Title', rot{i});
        graficarSujeto(tabi, items(i).res, rot{i}, titSes, cfg, txtCorto);
    end

    guardarFigura(fig, carpetaFig, sprintf('ventana_%s', sesion));

    out = struct('fig', fig, 'orden', orden, 'filasComparacion', {filasComparacion}, 'tablaTotal', tablaTotal, ...
        'tablaResumen', tablaResumen, 'sesion', sesion);

end
