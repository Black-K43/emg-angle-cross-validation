function r2 = calcularR2(yReal, yPred)
% R^2 = 1 - SSres/SStot entre real y estimado.

    yReal = yReal(:);
    yPred = yPred(:);

    ssRes = sum((yReal - yPred).^2);
    ssTot = sum((yReal - mean(yReal)).^2);

    if ssTot == 0
        r2 = NaN;
    else
        r2 = 1 - ssRes / ssTot;
    end

end
