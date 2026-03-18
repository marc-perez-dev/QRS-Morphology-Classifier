function [p, indice_mejor] = IdentificaPatron(patrones,QRS,umbral)
if nargin < 3
        umbral = 0.9; % Valor por defecto si no se especifica
end
if isempty(patrones)
    p = 0;
    return
end
C = corr(patrones', QRS'); 
    
    % Buscamos el valor máximo de correlación y su índice
    [max_corr, indice_mejor] = max(C);
    
    if max_corr >= umbral
        p = indice_mejor; % Devolvemos el índice del patrón que mejor encaja
    else
        p = 0; % No se parece suficiente a ninguno
    end
end