function mb = memoriaMatlabMB()
% Memoria (MB) del proceso de MATLAB. Windows: memory | Linux: /proc | macOS: ps.

    mb = NaN;

    try
        if ispc
            u = memory;
            mb = u.MemUsedMATLAB / 2^20;
        elseif isunix && ~ismac
            t = fileread('/proc/self/status');
            tok = regexp(t, 'VmRSS:\s+(\d+)\s+kB', 'tokens', 'once');
            mb = str2double(tok{1}) / 1024;
        else
            [~, o] = system(sprintf('ps -o rss= -p %d', feature('getpid')));
            mb = str2double(o) / 1024;
        end
    catch
    end

end
