function guardarFigura(fig, carpeta, nombre)
% Guarda la figura en .fig y .png. Una figura con Visible = 'off' se guardaría oculta,
% por eso se hace visible un instante antes de guardarla.

    nombre = regexprep(nombre, '[^\w\-]', '_');
    base = fullfile(carpeta, nombre);

    visibleAntes = get(fig, 'Visible');
    set(fig, 'Visible', 'on');
    drawnow;

    try
        savefig(fig, [base '.fig']);
    catch
    end

    try
        exportgraphics(fig, [base '.png'], 'Resolution', 150);
    catch
        % exportgraphics no sirve con varios contenedores: se usa print
        try
            print(fig, [base '.png'], '-dpng', '-r150');
        catch
        end
    end

    set(fig, 'Visible', visibleAntes);

end
