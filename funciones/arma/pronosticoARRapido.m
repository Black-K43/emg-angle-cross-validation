function v = pronosticoARRapido(presample, arCoefs, H, deltaNivel)
% Pronóstico a H pasos de un AR puro (equivale a forecast() con constante 0).

    presample = presample(:);

    mu = mean(presample);
    y0 = presample - mu;

    p = numel(arCoefs);

    if p == 0
        v = mu + deltaNivel;
        return;
    end

    arCoefs = -estabilizarPolinomio(-arCoefs);

    buf = y0(end - p + 1 : end)';

    for h = 1:H
        nxt = arCoefs * buf(end:-1:1)';  % phi1*y(t) + phi2*y(t-1) + ...
        buf = [buf(2:end), nxt];
    end

    v = buf(end) + mu + deltaNivel;

    if ~isfinite(v)
        v = mu + deltaNivel;
    end

end
