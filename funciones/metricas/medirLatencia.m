function L = medirLatencia(ultimo, d, orden, cfg, modoLat)
% Costo de estimar UNA muestra en tiempo real (un núcleo, sin parfor).

    W = cfg.W;
    H = cfg.H;

    N = numel(d.teAng);

    startsT = (1 : cfg.paso : (N - W - H + 1))';
    endsT = startsT + W - 1;

    nLat = min(cfg.nBloquesLatencia, numel(startsT));
    idxLat = round(linspace(1, numel(startsT), nLat));

    pAng = orden(3,1);
    qAng = orden(3,2);
    nRel = pAng + qAng;

    tEtapa = NaN(nLat, 6);
    Lmax = max([cfg.escalaNivel, cfg.escalasContexto]);
    usaRapido = isfield(ultimo, 'bosqueRapido') && isstruct(ultimo.bosqueRapido) && ultimo.bosqueRapido.valido;

    for k = 1:nLat

        b = idxLat(k);
        i1 = startsT(b);
        i2 = endsT(b);

        tTot = tic;

        t1 = tic;
        [a1, m1, ~] = ajustarARMABloque(d.teE1(i1:i2), orden(1,1), orden(1,2), cfg.metodoAR);
        [a2, m2, ~] = ajustarARMABloque(d.teE2(i1:i2), orden(2,1), orden(2,2), cfg.metodoAR);
        tEtapa(k, 1) = toc(t1);

        puroLat = ismember(modoLat, {'EMG', 'EMG_anc'});

        if puroLat

            % Como estimarUnaPrediccion(), con un cronómetro por etapa
            lo = max(1, i2 - Lmax + 1);
            e1 = d.teE1(lo:i2);
            e2 = d.teE2(lo:i2);

            tC = tic;
            xb = [a1(:)', m1(:)', a2(:)', m2(:)'];
            if ~all(isfinite(xb)), xb = ultimo.XdefFold; end
            Fb = estadisticosBloques9(e1(end-W+1:end), e2(end-W+1:end), zeros(W, 1), 1, W);
            z  = featuresEMGPura(e1, e2, xb, Fb, numel(e1), cfg);
            tEtapa(k, 5) = toc(tC);

            t2 = tic;
            if usaRapido
                predecirBosqueRapido(ultimo.bosqueRapido, z);
            else
                predict(ultimo.modeloPuro, z);
            end
            tEtapa(k, 2) = toc(t2);
            tEtapa(k, 3) = 0;
            tEtapa(k, 4) = toc(tTot);

            t6 = tic;
            predict(ultimo.modeloPuro, z);
            tEtapa(k, 6) = toc(t6);
            continue;

        end

        t2 = tic;
        xb = [a1(:)', m1(:)', a2(:)', m2(:)'];
        if ~all(isfinite(xb)), xb = ultimo.XdefFold; end

        cp = NaN(1, nRel);
        for j = 1:nRel
            cp(j) = predict(ultimo.modelosCoef{j}, xb);
        end

        Fb = estadisticosBloques9(d.teE1, d.teE2, d.teAng, i1, i2);
        dn = predict(ultimo.modelosNivel.(modoLat), entradasNivel(modoLat, xb, Fb));
        tEtapa(k, 2) = toc(t2);

        t3 = tic;
        if qAng == 0
            pronosticoARRapido(d.teAng(i1:i2), cp(1:pAng), H, dn);
        else
            pronosticarBloque(d.teAng(i1:i2), cp(1:pAng), cp(pAng+1:pAng+qAng), H, dn);
        end
        tEtapa(k, 3) = toc(t3);

        tEtapa(k, 4) = toc(tTot);

    end

    L.n = nLat;
    L.mediana = 1000 * median(tEtapa, 1, 'omitnan');
    L.p95     = 1000 * prctile(tEtapa, 95, 1);
    L.maximo  = 1000 * max(tEtapa, [], 1);

    if ismember(modoLat, {'EMG', 'EMG_anc'})
        mc = []; mn = []; mp = ultimo.modeloPuro;
    else
        mc = ultimo.modelosCoef; mn = ultimo.modelosNivel.(modoLat); mp = [];
    end
    info1 = whos('mc');
    info2 = whos('mn');
    info3 = whos('mp');
    L.memoriaMB = (info1.bytes + info2.bytes + info3.bytes) / 1e6;

    L.usaRapido = usaRapido;
    L.difBosque = NaN;
    L.memRapidoMB = NaN;
    if usaRapido
        L.difBosque = ultimo.bosqueRapido.difMax;
        L.memRapidoMB = ultimo.bosqueRapido.MB;
    end

end
