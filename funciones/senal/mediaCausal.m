function m = mediaCausal(env, idxFin, L)
% Media de env(i-L+1 : i) para cada i en idxFin (ventana más corta al inicio).

    idxFin = idxFin(:);
    lo = max(1, min(idxFin) - L + 1);
    cs = [0; cumsum(env(lo : max(idxFin)))];
    b = idxFin - lo + 1;                 % posición en el recorte
    a = max(b - L, 0);
    m = (cs(b + 1) - cs(a + 1)) ./ (b - a);

end
