function M = entrenarModelos(ids, cacheSuj, D, orden, cfg)
% Entrena los modelos de los modos elegidos con las filas de los sujetos 'ids'.

    tEnt = tic;

    pAng = orden(3,1);
    qAng = orden(3,2);
    nRel = pAng + qAng;

    X = []; F = []; ARa = []; MAa = []; dNiv = []; ok = [];

    for s = ids
        t = cacheSuj{s}.tr;
        X    = [X;    t.X];     %#ok<AGROW>
        F    = [F;    t.F];     %#ok<AGROW>
        ARa  = [ARa;  t.ARa];   %#ok<AGROW>
        MAa  = [MAa;  t.MAa];   %#ok<AGROW>
        dNiv = [dNiv; t.dNiv];  %#ok<AGROW>
        ok   = [ok;   t.ok];    %#ok<AGROW>
    end

    Y = [ARa, MAa];

    puro = any(ismember(cfg.modos, {'EMG', 'EMG_anc'}));

    validas = ok & all(isfinite(X), 2) & all(isfinite(F), 2) & all(isfinite(Y), 2) & isfinite(dNiv);

    if sum(validas) < 50
        error('Muy pocas filas de entrenamiento válidas (%d).', sum(validas));
    end

    seg = struct('puro', 0, 'coef', 0, 'nivel', 0);

    M = struct();
    M.modelosCoef  = {};
    M.modelosNivel = struct();
    M.modeloPuro   = [];

    if puro
        % Modo puro: EMG -> ángulo absoluto en t+H
        Zp = []; yAbs = [];
        for s = ids
            t = cacheSuj{s}.tr;
            st = iniciosTrain(cacheSuj{s}.seed, numel(D(s).trAng), cfg);
            en = st + cfg.W - 1;
            Zp = [Zp; featuresEMGPura(D(s).trE1, D(s).trE2, t.X, t.F, en, cfg)]; %#ok<AGROW>
            yAbs = [yAbs; t.dNiv + t.F(:, 9)]; %#ok<AGROW>
        end
        validas = validas & all(isfinite(Zp), 2) & isfinite(yAbs);

        Zv = Zp(validas, :);
        yv = yAbs(validas);

        t1 = tic;
        M.modeloPuro = entrenarRF(Zv, yv, cfg);
        seg.puro = toc(t1);

        if cfg.bosqueRapido
            M.bosqueRapido = prepararBosqueRapido(M.modeloPuro, Zv(1:min(300, size(Zv, 1)), :));
        end
    end

    modosAR = setdiff(cfg.modos, {'EMG', 'EMG_anc'}, 'stable');

    if ~isempty(modosAR)
        % Modos con pronóstico AR
        t1 = tic;
        M.modelosCoef = cell(1, nRel);
        for j = 1:nRel
            M.modelosCoef{j} = entrenarRF(X(validas, :), Y(validas, j), cfg);
        end
        seg.coef = toc(t1);

        t1 = tic;
        for m = 1:numel(modosAR)
            modo = modosAR{m};
            Z = entradasNivel(modo, X(validas, :), F(validas, :));
            M.modelosNivel.(modo) = entrenarRF(Z, dNiv(validas), cfg);
        end
        seg.nivel = toc(t1);
    end

    M.XdefFold  = mean(X(validas, :), 1);
    M.coefMedio = mean(Y(validas, :), 1);
    M.filas     = sum(validas);
    M.seg       = seg;
    M.segEntrena = toc(tEnt);

end
