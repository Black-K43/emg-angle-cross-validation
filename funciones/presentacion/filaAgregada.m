function f = filaAgregada(nombre, sel, met, fun)
% Fila de una tabla con una estadistica (media, desv., min, max) de cada metrica sobre un grupo.

    nM = size(met, 1);
    f = cell(1, nM + 1);
    f{1} = nombre;

    for j = 1:nM
        f{j + 1} = fmtN(fun(met{j, 1}(sel)), met{j, 2});
    end

end
