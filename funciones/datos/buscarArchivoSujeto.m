function ruta = buscarArchivoSujeto(base, n, mov, tipo)
% Busca <n>_<mov>_<tipo>_0.txt en la carpeta y sus subcarpetas.

    nombre = sprintf('%d_%s_%s_0.txt', n, mov, tipo);
    d = dir(fullfile(base, '**', nombre));

    if isempty(d)
        ruta = '';
    else
        ruta = fullfile(d(1).folder, d(1).name);
    end

end
