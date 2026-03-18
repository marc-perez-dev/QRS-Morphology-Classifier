function [tipo_QRS, patrones, num_complejos] = ClasificaComplejos(QRS, umbral, max_patrones, fs)
    % ClasificaComplejos Clasifica los complejos QRS por similitud morfológica.
    %   umbral: (Opcional) Umbral de correlación para IdentificaPatron (default 0.9).
    %   max_patrones: (Opcional) Máximo número de patrones permitidos. 0 para sin límite.
    %   fs: (Opcional) Frecuencia de muestreo.

    % Valores por defecto
    if nargin < 2 || isempty(umbral), umbral = 0.9; end
    if nargin < 3 || isempty(max_patrones), max_patrones = 0; end
    if nargin < 4 || isempty(fs), fs = 1; end

    numeroQRS = size(QRS, 1);
    numeroPuntos = size(QRS, 2);
    
    tipo_QRS = zeros(numeroQRS, 1);
    patrones = zeros(numeroQRS, numeroPuntos); % Preasignación al caso extremo 
    
    k = 0; % Para contar los patrones encontrados
    
    for i = 1:numeroQRS
        QRSactual = QRS(i, :);
        
        % Vamos a identificar el QRSactual
        if k == 0
            p = 0; % Si no hay patrones registrados, no comparamos nada
        else
            % Solo pasamos las filas 1 hasta k (las que no son filas de ceros)
            % Pasamos el umbral configurado
            p = IdentificaPatron(patrones(1:k, :), QRSactual, umbral);
        end
        
        % En función de si hemos asignado a un patrón ya existente o no
        % O recalculamos el patrón o guardamos un nuevo patrón
        if p == 0
            % No hemos asignado a ningún patrón
            k = k + 1; % Aumentamos el contador de patrones
            
            tipo_QRS(i) = k; % El ID es el nuevo valor de k
            patrones(k, :) = QRSactual; % Guardamos el patrón
        else
            % Sí hemos asignado a un patrón
            tipo_QRS(i) = p;
            
            % Actualizamos el patrón (media ponderada)
            patrones(p, :) = 0.5 * patrones(p, :) + 0.5 * QRSactual;
        end
    end
    
    % Nos quedamos solo con las k filas válidas
    patrones = patrones(1:k, :);
    
    % Si se solicita reducción y hemos excedido el máximo
    if max_patrones > 0 && k > max_patrones
        [tipo_QRS, patrones, num_complejos] = ReducirPatrones(QRS, tipo_QRS, patrones, max_patrones, fs);
    else
        % Conteo normal si no hay reducción
        num_complejos = zeros(1, k);
        for j = 1:k
            num_complejos(j) = sum(tipo_QRS == j);
        end
    end
end
