function guardarTablaCSV(carpeta, nombre, enc, datos)
% Guarda una tabla (encabezado + datos) como CSV, sin detener la corrida si falla.

    try
        writecell([enc(:)'; datos], fullfile(carpeta, [nombre '.csv']));
    catch
    end

end
