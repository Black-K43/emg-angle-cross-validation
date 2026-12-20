function Z = entradasNivel(modo, X, F)
% Arma la matriz de entradas del modelo de nivel segun el modo (EMG_AR, EMG_ang, ang).

    switch modo
        case 'EMG_AR'
            Z = [X, F(:, 1:6)];
        case 'EMG_ang'
            Z = [X, F];
        case 'ang'
            Z = F(:, 7:9);
        otherwise
            error('Modo desconocido: %s', modo);
    end

end
