function Z = featuresEMGPura(env1, env2, X, F, idxFin, cfg)
% Características que usan solo EMG (nada de ángulo):
%   X: coeficientes ARMA de EMG1/EMG2
%   F(:,1:6)/nivel: media, desv. y último de cada envolvente, divididos por el nivel EMG reciente
%   contexto: medias causales a varias escalas / nivel, y balance entre canales

    n1 = mediaCausal(env1, idxFin, cfg.escalaNivel) + eps;
    n2 = mediaCausal(env2, idxFin, cfg.escalaNivel) + eps;

    nE = numel(cfg.escalasContexto);
    M1 = zeros(numel(idxFin), nE);
    M2 = zeros(numel(idxFin), nE);
    for i = 1:nE
        M1(:, i) = mediaCausal(env1, idxFin, cfg.escalasContexto(i));
        M2(:, i) = mediaCausal(env2, idxFin, cfg.escalasContexto(i));
    end

    Fn = [F(:, 1:3) ./ n1, F(:, 4:6) ./ n2];
    Z = [X, Fn, M1 ./ n1, M2 ./ n2, (M1 - M2) ./ (M1 + M2 + eps), log(n1 ./ n2)];

end
