function graficarSujeto(parent, r, rotulo, titSes, cfg, txtParam)
% Gráfica de una prueba: ángulo real vs estimado, distribución del error y parámetros.

    N = r.N;
    t = (0:N-1)' / cfg.Fs;

    modo = cfg.modos{1};
    mm = r.modos.(modo);
    real = r.real(:);
    err = real - r.est.(modo)(:);
    ok = isfinite(err);

    cReal = [0.85 0.22 0.25];
    colores = {[0.13 0.47 0.85], [0.10 0.62 0.45], [0.95 0.55 0.10], [0.45 0.25 0.75]};
    cTeal = [0.10 0.60 0.65];

    tl = tiledlayout(parent, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
    title(tl, sprintf('%s | prueba: sujeto %s | R = %.3f  R^2 = %.3f  RMSE = %.2f  Fitness = %.1f%%', ...
        titSes, rotulo, mm.corr, mm.R2corr, mm.RMSE, mm.fitness), 'Interpreter', 'none');

    nexttile(tl, 1, [1 3]);
    hold on;
    plot(t, real, '-', 'Color', cReal, 'LineWidth', 1.2, 'DisplayName', 'Ángulo real');
    for m = 1:numel(cfg.modos)
        plot(t, r.est.(cfg.modos{m}), '-', 'Color', colores{m}, 'LineWidth', 1.0, 'DisplayName', cfg.etiquetas{m});
    end
    hold off;
    xlabel('Tiempo (s)'); ylabel('Ángulo'); grid on; xlim([t(1) t(end)]);
    title(sprintf('Ángulo real vs estimado (H = %d muestras = %.1f ms)', cfg.H, 1000 * cfg.H / cfg.Fs));
    legend('Location', 'best');

    nexttile(tl, 4, [1 2]);
    histogram(err(ok), 30, 'FaceColor', cTeal, 'EdgeColor', 'w');
    xlabel('Error (real - estimado)'); ylabel('Frecuencia'); grid on;
    title('Distribución del error');

    ax = nexttile(tl, 6);
    axis(ax, 'off');
    text(ax, 0, 0.5, txtParam, 'Units', 'normalized', 'VerticalAlignment', 'middle', 'FontSize', 9, 'Interpreter', 'none');

end
