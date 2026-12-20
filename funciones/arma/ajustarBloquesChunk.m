function [AR, MA, ok] = ajustarBloquesChunk(senal, starts, ends_, p, q, metodo)
% Ajusta ARMA(p,0,q) a cada bloque de 'senal'; los bloques se reparten entre los núcleos.

    nB = numel(starts);

    pool = gcp('nocreate');

    if isempty(pool)
        nW = 1;
    else
        nW = pool.NumWorkers;
    end

    nCh = min(nB, max(1, 6 * nW));
    bordes = round(linspace(0, nB, nCh + 1));

    ARc = cell(nCh, 1);
    MAc = cell(nCh, 1);
    OKc = cell(nCh, 1);

    parfor c = 1:nCh

        warning('off', 'all');

        idx = (bordes(c) + 1) : bordes(c + 1);
        n = numel(idx);

        arL = NaN(n, max(p, 1));
        maL = NaN(n, max(q, 1));
        okL = false(n, 1);

        for i = 1:n

            b = idx(i);

            [a, m, o] = ajustarARMABloque(senal(starts(b):ends_(b)), p, q, metodo);

            if p > 0, arL(i, 1:p) = a; end
            if q > 0, maL(i, 1:q) = m; end

            okL(i) = o;

        end

        ARc{c} = arL;
        MAc{c} = maL;
        OKc{c} = okL;

    end

    AR = vertcat(ARc{:});
    MA = vertcat(MAc{:});
    ok = vertcat(OKc{:});

    if p == 0, AR = zeros(nB, 0); else, AR = AR(:, 1:p); end
    if q == 0, MA = zeros(nB, 0); else, MA = MA(:, 1:q); end

end
