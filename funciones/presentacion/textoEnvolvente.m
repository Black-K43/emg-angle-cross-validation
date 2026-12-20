function s = textoEnvolvente(cfg)
% Descripcion de la envolvente EMA con sus parametros.

    a = 1 - exp(-2 * pi * cfg.emaFcHz / cfg.Fs);
    s = sprintf('ema (fc = %g Hz, alpha = %.4f, tau = %.1f ms)', cfg.emaFcHz, a, 1000 / (2 * pi * cfg.emaFcHz));

end
