function [latidos, valid_R_original_indices] = enventanaQRS(ECG, v_ant, v_pos)
    % Calculo cuántas muestras corresponden a las ventanas de tiempo
    n_ant = round(v_ant/1000 * ECG.fs); % hay que usar round porque los índices deben ser enteros
    n_pos = round(v_pos/1000 * ECG.fs);
    
    % +1 porque incluimos la muestra central (el pico R)
    ancho_ventana = n_ant + n_pos + 1; 
    
    num_muestras_total = length(ECG.senyal);
    num_QRS = length(ECG.R);
    valid_R_original_indices = [];
    
    % Preasignamos una matriz temporal con el tamaño máximo posible
    latidos_temp = zeros(num_QRS, ancho_ventana);
    
    k = 0; % Contamos los latidos válidos (para poder eliminar el primero o el último si se salen)

    for i = 1:num_QRS
        idx_R = ECG.R(i);
        
        idx_l = idx_R - n_ant;
        idx_r = idx_R + n_pos;
        
        % Comprobación de límites 
        if idx_l >= 1 && idx_r <= num_muestras_total
            % Si es válido, incrementamos k y guardamos en la fila k (no en i)
            k = k + 1;
            latidos_temp(k, :) = ECG.senyal(1,idx_l:idx_r);
            valid_R_original_indices = [valid_R_original_indices, i];
        else
            % Si no es válido, simplemente no hacemos nada (no incrementamos k)
            % y pasamos al siguiente.
        end
    end
    
    % Recortamos la matriz para quitar las filas sobrantes del final
    % por si nos ha salido el primer o el último latido imposibles
    latidos = latidos_temp(1:k, :);
end