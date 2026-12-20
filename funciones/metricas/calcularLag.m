function lag = calcularLag(real, est, lagMax, paso)
% Desfase (muestras) donde la curva estimada se parece más a la real; lag > 0: estimada retrasada.

    n = numel(real);

    mejor = -Inf;
    lag = 0;

    for L = -lagMax:paso:lagMax

        if L >= 0
            a = real(1:n - L);
            b = est(1 + L:n);
        else
            a = real(1 - L:n);
            b = est(1:n + L);
        end

        c = corr(a, b);

        if isfinite(c) && c > mejor
            mejor = c;
            lag = L;
        end

    end

end
