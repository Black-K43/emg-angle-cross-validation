function tablaEnTab(tab, titulo, enc, datos, anchos)
% Tabla dentro de una pestaña (uitable). anchos = fracciones del ancho por columna (opcional).

    uicontrol(tab, 'Style', 'text', 'String', titulo, 'Units', 'normalized', ...
        'Position', [0.01 0.92 0.98 0.06], 'FontSize', 13, 'FontWeight', 'bold', ...
        'BackgroundColor', 'w', 'HorizontalAlignment', 'left');

    h = uitable(tab, 'Data', datos, 'ColumnName', enc, 'RowName', {}, 'Units', 'normalized', ...
        'Position', [0.01 0.02 0.98 0.88], 'FontSize', 12);

    if ~isempty(anchos)
        try
            set(h, 'Units', 'pixels');
            pw = get(h, 'Position');
            set(h, 'ColumnWidth', num2cell(floor(anchos * (pw(3) - 30))));
            set(h, 'Units', 'normalized');
        catch
        end
    end

end
