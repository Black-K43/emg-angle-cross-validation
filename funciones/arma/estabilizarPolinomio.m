function coefsEstables = estabilizarPolinomio(coefs, margenMax)
% Encoge los coeficientes de un polinomio AR hasta que todas sus raices queden dentro del circulo unidad.

    if nargin < 2
        margenMax = 0.97;
    end

    coefsEstables = coefs(:)';

    if isempty(coefsEstables) || all(coefsEstables == 0)
        return;
    end

    maxIter = 100;
    factor = 0.95;

    for iter = 1:maxIter

        raices = roots([1, coefsEstables]);

        if isempty(raices) || max(abs(raices)) < margenMax
            return;
        end

        coefsEstables = coefsEstables * factor;

    end

    coefsEstables = zeros(size(coefsEstables));

end
