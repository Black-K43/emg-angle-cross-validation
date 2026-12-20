function env = calcularEnvolvente(x, cfg)
% Envolvente causal de la senal EMG: filtro exponencial (EMA) sobre |x|.

    xa = abs(x(:));
    a = 1 - exp(-2 * pi * cfg.emaFcHz / cfg.Fs);
    env = filter(a, [1, -(1 - a)], xa, (1 - a) * xa(1));

end
