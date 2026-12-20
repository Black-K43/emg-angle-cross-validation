function imprimirTabla(titulo, enc, filas, sepAntes)
% Imprime una tabla alineada en la consola (solo caracteres ASCII para las líneas).

    nC = numel(enc);
    nF = size(filas, 1);

    w = zeros(1, nC);
    for j = 1:nC
        w(j) = numel(enc{j});
        for i = 1:nF
            w(j) = max(w(j), numel(filas{i, j}));
        end
    end

    sep = '+';
    for j = 1:nC
        sep = [sep repmat('-', 1, w(j) + 2) '+']; %#ok<AGROW>
    end

    fprintf('\n%s\n%s\n', titulo, sep);

    linea = '|';
    for j = 1:nC
        linea = [linea ' ' sprintf('%-*s', w(j), enc{j}) ' |']; %#ok<AGROW>
    end
    fprintf('%s\n%s\n', linea, sep);

    for i = 1:nF

        if any(sepAntes == i)
            fprintf('%s\n', sep);
        end

        linea = '|';
        for j = 1:nC
            if j == 1
                linea = [linea ' ' sprintf('%-*s', w(j), filas{i, j}) ' |']; %#ok<AGROW>
            else
                linea = [linea ' ' sprintf('%*s', w(j), filas{i, j}) ' |']; %#ok<AGROW>
            end
        end
        fprintf('%s\n', linea);

    end

    fprintf('%s\n', sep);

end
