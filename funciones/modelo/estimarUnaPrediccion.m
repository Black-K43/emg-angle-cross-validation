function y = estimarUnaPrediccion(M, e1, e2, cfg, orden)
% UNA predicción en tiempo real, solo con EMG.
%   e1, e2: envolventes de los dos canales (últimas muestras hasta el instante actual)
%   M: modelo cargado de modelo_final.mat

    W = cfg.W;
    n = numel(e1);
    i1 = n - W + 1;

    [a1, m1] = ajustarARMABloque(e1(i1:n), orden(1,1), orden(1,2), cfg.metodoAR);
    [a2, m2] = ajustarARMABloque(e2(i1:n), orden(2,1), orden(2,2), cfg.metodoAR);

    xb = [a1(:)', m1(:)', a2(:)', m2(:)'];
    if ~all(isfinite(xb)), xb = M.XdefFold; end

    Fb = estadisticosBloques9(e1(i1:n), e2(i1:n), zeros(W, 1), 1, W);
    z  = featuresEMGPura(e1, e2, xb, Fb, n, cfg);

    if isfield(M, 'bosqueRapido') && M.bosqueRapido.valido
        y = predecirBosqueRapido(M.bosqueRapido, z);
    else
        y = predict(M.modeloPuro, z);
    end

end
