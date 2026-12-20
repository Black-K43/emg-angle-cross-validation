function m = metricas(real, est, cfg)
% Calcula R, R^2, RMSE, MAE, NRMSE, Fitness y lag entre la senal real y la estimada.

    f = isfinite(real(:)) & isfinite(est(:));

    r = real(f);
    e = est(f);

    err = r(:) - e(:);

    m.n = numel(r);
    m.R2 = calcularR2(r, e);

    c = corr(r(:), e(:));

    m.corr = c;
    m.R2corr = c^2;
    m.RMSE = sqrt(mean(err.^2));
    m.MAE = mean(abs(err));

    rango = max(r) - min(r);
    if rango == 0, rango = 1; end

    m.NRMSE = 100 * m.RMSE / rango;

    % Fitness: 100% = perfecto, 0% = igual que predecir la media
    den = norm(r(:) - mean(r));
    if den == 0, den = 1; end
    m.fitness = 100 * (1 - norm(err) / den);

    lagMax = min(cfg.lagMax, floor(numel(r) / 4));
    m.lag = calcularLag(r(:), e(:), lagMax, cfg.lagPaso);

end
