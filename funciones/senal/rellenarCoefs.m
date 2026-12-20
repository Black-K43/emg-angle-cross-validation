function X = rellenarCoefs(X, ok, Xdef)
% Donde el ARMA no se ajustó se repiten los últimos coeficientes válidos (al inicio, los típicos de entrenamiento).

    ultimo = Xdef;

    for b = 1:size(X, 1)

        if ok(b) && all(isfinite(X(b, :)))
            ultimo = X(b, :);
        else
            X(b, :) = ultimo;
        end

    end

end
