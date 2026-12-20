function y = predecirBosqueRapido(B, z)
% Estimación de UNA fila z con todos los árboles a la vez (cada paso baja un nivel).

    z = z(:);
    nodo = ones(B.nT, 1);

    for it = 1:B.mx

        lin = B.off + nodo;                   % posición del nodo actual de cada árbol
        h1  = double(B.c1(lin));
        activo = h1 > 0;                      % los que todavía no son hoja

        if ~any(activo), break; end

        izq = z(B.idx(lin)) < B.cut(lin);
        sig = double(B.c2(lin));
        sig(izq) = h1(izq);
        nodo(activo) = sig(activo);

    end

    y = B.w' * B.val(B.off + nodo);

end
