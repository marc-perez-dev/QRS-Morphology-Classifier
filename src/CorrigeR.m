function R_corregida = CorrigeR(senyal, R_posiciones, search_window)
% CORRIGER Corrige las posiciones de los picos R buscando el máximo local.
%
% R_corregida = CorrigeR(senyal, R_posiciones, search_window)
%
% Parámetros:
%   senyal: Vector de la señal (se usará la primera fila si es multicanal)
%   R_posiciones: Vector con los índices de los picos R a corregir
%   search_window: Número de muestras máximo a desplazarse para buscar el pico
%
% Devuelve:
%   R_corregida: Vector con las posiciones ajustadas al máximo local

if size(senyal, 1) > 1
    senyal = senyal(1, :);
end

% Pre-calculamos la energía (señal al cuadrado) para que la búsqueda sea 
% independiente de la polaridad y resalte el complejo QRS.
senyal_energia = senyal.^2;

num_peaks = length(R_posiciones);
signal_length = length(senyal_energia);
R_corregida = R_posiciones;

for p_idx = 1:num_peaks
    current_r_idx = R_posiciones(p_idx);
    
    % Asegurar que estamos dentro de los límites
    if current_r_idx < 1 || current_r_idx > signal_length
        continue;
    end

    % Definir la ventana de búsqueda simétrica alrededor de la posición inicial
    left_limit = max(1, current_r_idx - search_window);
    right_limit = min(signal_length, current_r_idx + search_window);
    
    % Extraer el segmento de energía y buscar el máximo absoluto en la ventana
    segmento = senyal_energia(left_limit:right_limit);
    [~, max_idx_rel] = max(segmento);
    
    % Ajustar la posición absoluta (compensando el desplazamiento del segmento)
    R_corregida(p_idx) = left_limit + max_idx_rel - 1;
end

end
