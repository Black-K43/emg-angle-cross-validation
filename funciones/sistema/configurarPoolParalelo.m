function nW = configurarPoolParalelo(nJobs)
% Abre (o reutiliza) el pool paralelo local con nJobs trabajadores; devuelve cuantos hay.

    pool = gcp('nocreate');

    if nJobs == 0
        if ~isempty(pool), delete(pool); end
        nW = 1;
        return;
    end

    if isempty(pool)
        try
            if nJobs == -1
                pool = parpool('local', 'IdleTimeout', Inf);
            else
                pool = parpool('local', nJobs, 'IdleTimeout', Inf);
            end
        catch
            try
                if nJobs == -1
                    pool = parpool('local');
                else
                    pool = parpool('local', nJobs);
                end
            catch ME
                warning('No se pudo iniciar el pool paralelo (%s). Se ejecuta en serie.', ME.message);
                nW = 1;
                return;
            end
        end
    end

    nW = pool.NumWorkers;

end
