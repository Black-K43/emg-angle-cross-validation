function est = estimarConModelo(M, te, d, orden, cfg)
% Estima la señal de un sujeto con modelos ya entrenados. te = coeficientes y estadísticos; d = envolventes.

    pAng = orden(3,1);
    qAng = orden(3,2);
    nRel = pAng + qAng;
    H = cfg.H;

    N  = te.N;
    nT = numel(te.startsT);

    Xt = rellenarCoefs(te.X, te.ok, M.XdefFold);

    coefPred = NaN(nT, nRel);

    for j = 1:numel(M.modelosCoef)
        coefPred(:, j) = predict(M.modelosCoef{j}, Xt);
    end

    ARpred = coefPred(:, 1:pAng);
    MApred = coefPred(:, pAng + 1 : pAng + qAng);

    ARmed = repmat(M.coefMedio(1:pAng), nT, 1);
    MAmed = repmat(M.coefMedio(pAng + 1 : pAng + qAng), nT, 1);

    idxObjetivo = te.endsT + H;

    est = struct();
    prPuro = [];

    for m = 1:numel(cfg.modos)

        modo = cfg.modos{m};

        if ismember(modo, {'EMG', 'EMG_anc'})
            if isempty(prPuro)
                Zt = featuresEMGPura(d.teE1, d.teE2, Xt, te.F, te.endsT, cfg);
                prPuro = predict(M.modeloPuro, Zt);
            end
            pr = prPuro;
            if strcmp(modo, 'EMG_anc')
                pr = anclarEstimacion(prPuro, d.teAng, te.endsT, idxObjetivo, N, cfg);
            end
            e = NaN(N, 1);
            e(idxObjetivo) = pr;
            if cfg.paso > 1, e = fillmissing(e, 'previous'); end
            est.(modo) = e;
            continue;
        end

        dNivPred = predict(M.modelosNivel.(modo), entradasNivel(modo, Xt, te.F));

        if strcmp(modo, 'ang')
            pr = pronosticarPuntos(d.teAng, te.startsT, te.endsT, ARmed, MAmed, dNivPred, H);
        else
            pr = pronosticarPuntos(d.teAng, te.startsT, te.endsT, ARpred, MApred, dNivPred, H);
        end

        e = NaN(N, 1);
        e(idxObjetivo) = pr;

        if cfg.paso > 1
            e = fillmissing(e, 'previous');   % solo información pasada
        end

        est.(modo) = e;

    end

end
