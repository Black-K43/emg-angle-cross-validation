function [resArr, ultimo] = ejecutarRonda(idTrain, idTest, cacheSuj, D, orden, cfg, sujetoPrueba)
    % Una ronda: entrena con los archivos train de idTrain (los demás sujetos)
    % y estima por completo el archivo test del sujeto excluido (idTest).

    tRonda = tic;

    rng(cfg.seed + 1000 + sujetoPrueba);

    ramBase = memoriaMatlabMB();

    M = entrenarModelos(idTrain, cacheSuj, D, orden, cfg);

    ramEnt = max(ramBase, memoriaMatlabMB());

    resArr = cell(1, numel(idTest));

    for j = 1:numel(idTest)

        u = idTest(j);
        tPrueba = tic;

        te = cacheSuj{u}.te;
        d  = D(u);
        N  = te.N;

        idxObjetivo = te.endsT + cfg.H;

        est = estimarConModelo(M, te, d, orden, cfg);

        estPers = NaN(N, 1);
        estPers(idxObjetivo) = d.teAng(te.endsT);

        if cfg.paso > 1
            estPers = fillmissing(estPers, 'previous');
        end

        res = struct();
        res.sujeto = sujetoPrueba;
        res.unidad = u;
        res.N = N;
        res.real = d.teAng;
        res.est = est;
        res.estPers = estPers;

        for m = 1:numel(cfg.modos)
            res.modos.(cfg.modos{m}) = metricas(d.teAng, est.(cfg.modos{m}), cfg);
        end

        res.pers = metricas(d.teAng, estPers, cfg);
        res.filasEntrenamiento = M.filas;
        res.segEntrena = M.segEntrena;
        res.segPrueba = toc(tPrueba);
        res.ramBase = ramBase;
        res.ramEnt  = ramEnt;
        res.ramPred = max(ramBase, memoriaMatlabMB());
        res.memoriaMB = res.ramPred;
        res.segundos = toc(tRonda);

        resArr{j} = res;

    end

    ultimo = struct('sujeto', sujetoPrueba, 'modelosCoef', {M.modelosCoef}, 'modelosNivel', M.modelosNivel, ...
        'XdefFold', M.XdefFold, 'modeloPuro', {M.modeloPuro});

    if isfield(M, 'bosqueRapido')
        ultimo.bosqueRapido = M.bosqueRapido;
    end

end
