function modelo = entrenarRF(X, y, cfg)
% Entrena el Random Forest (fitrensemble, Bag) con las filas validas de X e y.

    filas = all(isfinite(X), 2) & isfinite(y(:));

    X = X(filas, :);
    y = y(filas);

    usarPar = ~isempty(gcp('nocreate'));

    try
        if usarPar
            modelo = fitrensemble(X, y, 'Method', 'Bag', ...
                'NumLearningCycles', cfg.numArboles, ...
                'Options', statset('UseParallel', true));
        else
            modelo = fitrensemble(X, y, 'Method', 'Bag', 'NumLearningCycles', cfg.numArboles);
        end
    catch
        modelo = fitrensemble(X, y, 'Method', 'Bag', 'NumLearningCycles', cfg.numArboles);
    end

    try
        modelo = compact(modelo);
    catch
    end

end
