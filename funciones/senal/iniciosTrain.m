function starts = iniciosTrain(semilla, Ntr, cfg)
% Reproduce los inicios de bloque de calcularCacheSujeto (misma semilla del archivo).

    rng(semilla);
    maxInicio = Ntr - cfg.W - max(cfg.W, cfg.H) + 1;
    starts = randi(maxInicio, cfg.bloquesPorSujeto, 1);

end
