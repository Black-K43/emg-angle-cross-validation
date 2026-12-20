function dibujarResumen(parent, datosBar, rot, cdat, tituloGlobal, txtRec)
% Dibuja las barras resumen por sujeto de una sesion dentro de una pestana.

    nI = numel(rot);

    tl = tiledlayout(parent, 2, 4, 'TileSpacing', 'compact', 'Padding', 'compact');

    for i = 1:size(datosBar, 1)
        nexttile(tl);
        b = bar(1:nI, datosBar{i, 1}, 'FaceColor', 'flat');
        b.CData = cdat;
        grid on; xticks(1:nI); xticklabels(rot); xtickangle(45); xlabel('Prueba (sujeto)');
        title(sprintf('%s (media = %.4g)', datosBar{i, 2}, mean(datosBar{i, 1}, 'omitnan')));
    end

    ax = nexttile(tl);
    axis(ax, 'off');
    text(ax, 0, 1, txtRec, 'VerticalAlignment', 'top', 'FontSize', 11);

    title(tl, tituloGlobal);

end
