function s = fmtN(x, f)
% Número como texto; '-' si no hay dato.

    if isempty(x) || ~isfinite(x)
        s = '-';
    else
        s = sprintf(f, x);
    end

end
