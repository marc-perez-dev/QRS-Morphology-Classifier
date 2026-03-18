function [tipo_QRS, patrones, num_complejos] = ClasificaCaracteristicas(QRS, features, umbral)
    % ClasificaCaracteristicas Clasifica los complejos QRS usando un umbral de 
    % distancia euclídea sobre las características (Leader Clustering).
    %
    % Entradas:
    %   QRS: Matriz de formas de onda [N_latidos x M_muestras]
    %   features: Matriz de características normalizadas [N_latidos x F_features]
    %   umbral: (Opcional) Distancia euclídea normalizada máxima para asignar 
    %           un latido a un clúster existente (default 1.0).
    %           Representa desviaciones típicas promedio por característica.
    %
    % Salidas:
    %   tipo_QRS: Vector con el ID del clúster asignado a cada latido.
    %   patrones: Matriz con la forma de onda promedio actualizada de cada clúster.
    %   num_complejos: Vector con el número de latidos en cada clúster.

    % Valor por defecto para el umbral (1.0 desviaciones típicas promedio)
    if nargin < 3 || isempty(umbral), umbral = 1.0; end

    numLatidos = size(features, 1);
    numFeatures = size(features, 2);
    
    % Factor de normalización para la distancia (Raíz del número de dimensiones)
    norm_factor = sqrt(numFeatures);
    
    % Inicialización de estructuras dinámicas
    tipo_QRS = zeros(numLatidos, 1);
    centros_features = []; % Centros en el espacio de características
    patrones = [];        % Formas de onda promedio (visualización)
    num_complejos = [];   % Conteo de elementos por clúster
    
    k = 0; % Contador de clústeres encontrados
    
    for i = 1:numLatidos
        featActual = features(i, :);
        qrsActual = QRS(i, :);
        
        indice_mejor = 0;
        dist_minima = inf;
        
        % 1. Buscar el clúster más cercano
        if k > 0
            % Calculamos distancias euclídeas a todos los centros existentes
            % Distancia = sqrt(sum((featActual - centros).^2))
            dif = centros_features - repmat(featActual, k, 1);
            distancias = sqrt(sum(dif.^2, 2)) / norm_factor;
            
            [dist_minima, indice_mejor] = min(distancias);
        end
        
        % 2. Decidir si asignar o crear nuevo clúster
        if k == 0 || dist_minima > umbral
            % Crear nuevo clúster
            k = k + 1;
            tipo_QRS(i) = k;
            centros_features(k, :) = featActual;
            patrones(k, :) = qrsActual;
            num_complejos(k) = 1;
        else
            % Asignar al clúster existente e actualizar promedios (media ponderada)
            % Usamos 0.5 para dar peso a la morfología reciente (combate derivas)
            tipo_QRS(i) = indice_mejor;
            
            centros_features(indice_mejor, :) = 0.5 * centros_features(indice_mejor, :) + 0.5 * featActual;
            patrones(indice_mejor, :) = 0.5 * patrones(indice_mejor, :) + 0.5 * qrsActual;
            num_complejos(indice_mejor) = num_complejos(indice_mejor) + 1;
        end
    end
end
