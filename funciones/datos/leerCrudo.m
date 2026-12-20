function [e1, e2, ang] = leerCrudo(rutaArchivo)
    % Columnas: 3 = EMG1 filtrado, 4 = EMG2 filtrado, 5 = ángulo.

    datos = readmatrix(rutaArchivo);

    if size(datos, 2) < 5
        error('El archivo %s no tiene las 5 columnas requeridas.', rutaArchivo);
    end

    e1  = datos(:, 3);
    e2  = datos(:, 4);
    ang = datos(:, 5);

    if ~all(isfinite(e1)) || ~all(isfinite(e2)) || ~all(isfinite(ang))
        error('El archivo %s tiene valores no finitos (NaN/Inf).', rutaArchivo);
    end

end
