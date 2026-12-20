function fila = filaEstad(nombre, v, f)
% Fila de tabla con media, desviacion, minimo y maximo de un vector.

    fila = {nombre, fmtN(mean(v, 'omitnan'), f), fmtN(std(v, 'omitnan'), f), fmtN(min(v), f), fmtN(max(v), f)};

end
