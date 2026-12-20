function [pEnc, qEnc, bicEnc, combos, bics] = estimarOrdenARMA(segmentos, maxP, maxQ)
% Elige (p,q) con el menor BIC sumado sobre todos los segmentos.

    [Pg, Qg] = ndgrid(0:maxP, 0:maxQ);
    combos = [Pg(:), Qg(:)];
    combos(all(combos == 0, 2), :) = [];

    nC = size(combos, 1);
    bics = NaN(nC, 1);

    parfor c = 1:nC

        p = combos(c, 1);
        q = combos(c, 2);

        total = 0;
        okTodos = true;

        for k = 1:numel(segmentos)

            seg = segmentos{k};

            try
                [~, ~, logL] = estimate(arima(p, 0, q), seg, 'Display', 'off');
                total = total + (-2 * logL + log(numel(seg)) * (p + q + 1));
            catch
                okTodos = false;
                break;
            end

        end

        if okTodos
            bics(c) = total;
        end

    end

    [bicEnc, i] = min(bics);

    if isnan(bicEnc)
        error('No se pudo ajustar ningún ARMA para estimar el orden.');
    end

    pEnc = combos(i, 1);
    qEnc = combos(i, 2);

end
