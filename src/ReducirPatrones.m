function [tipo_QRS_red, patrones_red, num_complejos_red] = ReducirPatrones(QRS, tipo_QRS, patrones, N, fs)
    % ReducirPatrones Reduce el número de patrones de QRS a un máximo de N y visualiza.
    %
    %   [tipo_QRS_red, patrones_red, num_complejos_red] = ReducirPatrones(QRS, tipo_QRS, patrones, N, fs)
    %
    %   Entradas:
    %       QRS: Matriz de latidos [num_latidos x num_muestras].
    %       tipo_QRS: Vector con el ID de clúster original para cada latido.
    %       patrones: Matriz de centroides originales [num_patrones_orig x num_muestras].
    %       N: Número máximo de patrones deseados.
    %       fs: Frecuencia de muestreo para el eje de tiempo.
    
    num_patrones_original = size(patrones, 1);
    num_total_qrs = size(QRS, 1);
    qrsLen = size(QRS, 2);
    t = (0:qrsLen-1)/fs;

    % 1. Contar cuántos complejos tiene cada patrón original
    conteos_orig = zeros(num_patrones_original, 1);
    for i = 1:num_patrones_original
        conteos_orig(i) = sum(tipo_QRS == i);
    end
    
    % 2. Identificar los N patrones más frecuentes (los "supervivientes")
    [~, indices_ordenados] = sort(conteos_orig, 'descend');
    indices_principales = indices_ordenados(1:min(N, num_patrones_original));
    
    % Mapeo de IDs originales a los nuevos IDs (1 a N)
    % map_orig_to_red(id_original) = id_final
    map_orig_to_red = zeros(num_patrones_original, 1);
    for i = 1:length(indices_principales)
        map_orig_to_red(indices_principales(i)) = i;
    end
    
    % 3. Reasignar los patrones minoritarios
    % Buscamos a qué patrón principal se parece más cada patrón minoritario
    patrones_red = patrones(indices_principales, :);
    
    for i = 1:num_patrones_original
        if map_orig_to_red(i) == 0 % Es un patrón minoritario
            % Comparamos su centroide original con los N nuevos centroides
            [~, mejor_match] = IdentificaPatron(patrones_red, patrones(i, :));
            map_orig_to_red(i) = mejor_match;
        end
    end
    
    % 4. Generar el nuevo vector de tipos
    tipo_QRS_red = map_orig_to_red(tipo_QRS);
    
    % 5. Calcular nuevos conteos, centroides y variabilidad (desviación típica)
    num_complejos_red = zeros(1, size(patrones_red, 1));
    std_red = zeros(size(patrones_red));
    for i = 1:size(patrones_red, 1)
        indices = find(tipo_QRS_red == i);
        num_complejos_red(i) = length(indices);
        if ~isempty(indices)
            patrones_red(i, :) = mean(QRS(indices, :), 1);
            if length(indices) > 1
                std_red(i, :) = std(QRS(indices, :), 0, 1);
            end
        end
    end

    fig = figure('Name', 'Análisis de Reducción de Patrones', 'NumberTitle', 'off');
    set(fig, 'Units', 'normalized', 'Position', [0.1 0.1 0.8 0.7]);
    
    N_final = size(patrones_red, 1);

    % Título global con información de la reducción
    sgtitle(sprintf('Reducción de %d a %d patrones (N_{max} = %d)', ...
        num_patrones_original, N_final, N), 'FontWeight', 'bold', 'FontSize', 20);

    % A. Panel Superior: Morfologías de los N patrones finales con sombreado de variabilidad
    for i = 1:N_final
        subplot(2, N_final, i);
        hold on;
        % Sombreado de variabilidad (media +/- std)
        upper_bound = patrones_red(i, :) + std_red(i, :);
        lower_bound = patrones_red(i, :) - std_red(i, :);
        fill([t, fliplr(t)], [upper_bound, fliplr(lower_bound)], [0.8 0.8 0.8], ...
            'EdgeColor', 'none', 'FaceAlpha', 0.5);
        
        % Línea del centroide
        plot(t, patrones_red(i, :), 'LineWidth', 1.8, 'Color', [0 0.447 0.741]);
        hold off;
        grid on;
        porcentaje = (num_complejos_red(i) / num_total_qrs) * 100;
        title(sprintf('Patrón %d\nn=%d (%.1f%%)', i, num_complejos_red(i), porcentaje), 'FontSize', 20, 'FontWeight', 'bold');
        if i == 1, ylabel('Amplitud (mV)'); end
        if fs > 1, xlabel('s'); else xlabel('muestras'); end
    end

    % B. Panel Inferior Izquierda: Gráfico de Transición (Barras)
    % Mostramos cómo los patrones originales se agruparon
    ax2 = subplot(2, 2, 3);
    colores_n = lines(N_final);
    
    hold on;
    for i = 1:num_patrones_original
        id_final = map_orig_to_red(i);
        bar(i, conteos_orig(i), 'FaceColor', colores_n(id_final, :), 'EdgeColor', 'none');
    end
    hold off;
    grid on;
    title('Agrupación de Patrones Originales');
    xlabel('ID Patrón Original');
    ylabel('Núm. Complejos');
    
    % Leyenda
    legend_str = arrayfun(@(x) sprintf('Final %d', x), 1:N_final, 'UniformOutput', false);
    h_lgd = gobjects(1, N_final);
    hold on; % Aseguramos que no se borren los bars anteriores
    for i = 1:N_final
        h_lgd(i) = bar(NaN, NaN, 'FaceColor', colores_n(i,:));
    end
    hold off;
    legend(h_lgd, legend_str, 'Location', 'best', 'FontSize', 20);

    % C. Panel Inferior Derecha: Tabla resumen 
    ID_Patron = (1:N_final)';
    n = num_complejos_red';
    Porcentaje = round((num_complejos_red' / num_total_qrs) * 100, 1);
    % Amplitud Pico-Pico
    Vpp_Medio = round(max(patrones_red, [], 2) - min(patrones_red, [], 2), 3);
    
    T_data = table(ID_Patron, n, Porcentaje, Vpp_Medio);
    
    % Dibujar la tabla en la figura
    uit = uitable(fig, 'Data', table2cell(T_data), ...
        'ColumnName', {'ID Patrón', 'n', 'Porcentaje', 'Vpp (Medio)'}, ...
        'Units', 'normalized', 'Position', [0.55 0.05 0.4 0.35]);
    
    fprintf('--- Reducción finalizada: de %d a %d patrones ---\n', num_patrones_original, N_final);
end
