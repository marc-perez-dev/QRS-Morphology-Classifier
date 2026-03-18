function vector_binario_final = AsignacionInteractiva(tipo_QRS, latidos, fs)
% ASIGNACIONINTERACTIVA Permite al usuario asignar etiquetas (N/V) a cada cluster visualmente.
%
%   vector_binario_final = AsignacionInteractiva(tipo_QRS, latidos, fs)
%
%   Entradas:
%       tipo_QRS: Vector con el ID de cluster para cada latido.
%       latidos: Matriz de latidos [num_latidos x num_muestras].
%       fs: Frecuencia de muestreo.
%
%   Salida:
%       vector_binario_final: Vector binario con la etiqueta asignada (0=N, 1=V).

tipos_presentes = unique(tipo_QRS);
num_tipos = numel(tipos_presentes);
qrsLen = size(latidos, 2);
t = (0:qrsLen-1)/fs;

% --- Visualización de los patrones ---
figure('Name', 'Clasificación de Tipos de QRS', 'NumberTitle', 'off');
cols = ceil(sqrt(num_tipos));
rows = ceil(num_tipos/cols);

for i = 1:num_tipos
    tipo = tipos_presentes(i);
    indices = find(tipo_QRS == tipo);
    if isempty(indices), continue; end
    
    ejemplo = mean(latidos(indices, :), 1); % Calcular el promedio de los latidos en el clúster
    subplot(rows, cols, i);
    plot(t, ejemplo);
    xlabel('Tiempo (s)');
    ylabel('Amplitud');
    title(sprintf('Tipo %d (n=%d)', tipo, length(indices)));
    grid on;
end

% --- Entrada interactiva ---
etiquetas_tipos = zeros(1, num_tipos); 
fprintf('--- Clasificación de tipos de QRS ---');
fprintf('Introduce N para Normal (0) o V para Ventricular (1)');

for i = 1:num_tipos
    valido = false;
    tipo_actual = tipos_presentes(i);
    while ~valido
        prompt = sprintf('Tipo %d: ¿Normal (N) o Ventricular (V)? ', tipo_actual);
        resp = upper(input(prompt, 's'));
        
        if strcmp(resp, 'N')
            etiquetas_tipos(i) = 0;
            valido = true;
        elseif strcmp(resp, 'V')
            etiquetas_tipos(i) = 1;
            valido = true;
        else
            fprintf('Entrada no válida. Por favor, introduce N o V.');
        end
    end
end

% --- Mapeo de etiquetas al vector final ---
vector_binario_final = zeros(size(tipo_QRS));
for i = 1:num_tipos
    vector_binario_final(tipo_QRS == tipos_presentes(i)) = etiquetas_tipos(i);
end

fprintf('Clasificación finalizada.');

end
