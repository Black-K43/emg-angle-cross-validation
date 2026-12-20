function pr = anclarEstimacion(prPuro, ang, endsT, idxObjetivo, N, cfg)
% Corrección de nivel con el ángulo real consultado solo cada cfg.periodoAnclaS segundos.

    P = max(1, round(cfg.periodoAnclaS * cfg.Fs));

    eRaw = NaN(N, 1);
    eRaw(idxObjetivo) = prPuro;
    eRaw = fillmissing(eRaw, 'previous');     % lo ya estimado hasta cada instante

    ta = floor(endsT / P) * P;                % último ancla <= instante de estimación
    sesgo = zeros(size(prPuro));

    for u = unique(ta(ta > 0))'
        i2 = u;
        i1 = max(1, u - cfg.W + 1);
        dif = ang(i1:i2) - eRaw(i1:i2);
        if any(isfinite(dif))
            sesgo(ta == u) = mean(dif, 'omitnan');
        end
    end

    pr = prPuro + cfg.gananciaAncla * sesgo;

end
