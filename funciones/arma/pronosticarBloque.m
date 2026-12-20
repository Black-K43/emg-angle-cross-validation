function pron = pronosticarBloque(presample, arCoefs, maCoefs, horizonte, deltaNivel)
% Pronóstico general con forecast() usando solo el bloque actual.

    if nargin < 5
        deltaNivel = 0;
    end

    presample = presample(:);

    mu = mean(presample);
    y0 = presample - mu;

    p = numel(arCoefs);
    q = numel(maCoefs);

    if p > 0
        arCoefs = -estabilizarPolinomio(-arCoefs);
    end

    if q > 0
        maCoefs = estabilizarPolinomio(maCoefs);
    end

    argsModelo = {'Constant', 0, 'Variance', 1};

    if p > 0
        argsModelo = [argsModelo, {'AR', num2cell(arCoefs)}];
    end

    if q > 0
        argsModelo = [argsModelo, {'MA', num2cell(maCoefs)}];
    end

    try
        modelo = arima(argsModelo{:});
        pron = forecast(modelo, horizonte, 'Y0', y0) + mu + deltaNivel;
    catch
        pron = (mu + deltaNivel) * ones(horizonte, 1);
    end

end
