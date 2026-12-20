function [arCoefs, maCoefs, ok] = ajustarARMABloque(segmento, p, q, metodo)
% Ajusta ARMA(p,0,q) a un bloque centrado (se le resta la media).
% 'yulewalker' (q = 0): coeficientes AR directos; 'mle': estimate(arima), iterativo.

    if nargin < 4, metodo = 'mle'; end

    segmento = segmento(:);
    segmento = segmento - mean(segmento);

    arCoefs = NaN(1, p);
    maCoefs = NaN(1, q);
    ok = false;

    if strcmp(metodo, 'yulewalker') && q == 0 && p > 0

        n = numel(segmento);

        if n <= p, return; end

        r = zeros(p + 1, 1);
        for k = 0:p
            r(k + 1) = sum(segmento(1:n-k) .* segmento(1+k:n)) / n;
        end

        if ~isfinite(r(1)) || r(1) <= eps, return; end    % bloque constante

        R = toeplitz(r(1:p));

        if rcond(R) < 1e-12, return; end

        a = R \ r(2:p+1);
        arCoefs = a(:)';
        ok = all(isfinite(arCoefs));
        return;

    end

    try

        modelo = arima(p, 0, q);
        modeloEstimado = estimate(modelo, segmento, 'Display', 'off');

        if p > 0, arCoefs = cell2mat(modeloEstimado.AR); end
        if q > 0, maCoefs = cell2mat(modeloEstimado.MA); end

        ok = all(isfinite(arCoefs)) && all(isfinite(maCoefs));

    catch
        % Bloque no ajustable: se marca como no válido.
    end

end
