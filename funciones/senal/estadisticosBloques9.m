function F = estadisticosBloques9(env1, env2, ang, starts, ends_)
    % Estadísticos de cada bloque (solo muestras del bloque, nunca del futuro).
    % Columnas:
    %   1-3 : media, desviación y último valor de la envolvente 1
    %   4-6 : media, desviación y último valor de la envolvente 2
    %   7   : último ángulo - media del ángulo del bloque
    %   8   : pendiente del ángulo en el bloque
    %   9   : media del ángulo del bloque

    nB = numel(starts);
    F = NaN(nB, 9);

    for b = 1:nB

        idx = starts(b):ends_(b);

        e1 = env1(idx);
        e2 = env2(idx);
        a  = ang(idx);

        F(b, :) = [mean(e1), std(e1), e1(end), ...
                   mean(e2), std(e2), e2(end), ...
                   a(end) - mean(a), (a(end) - a(1)) / numel(a), mean(a)];

    end

end
