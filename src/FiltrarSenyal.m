function ECG = FiltrarSenyal(ECG, f_alto, f_notch, f_bajo, mostrar_graficas)
% ECG = FiltrarSeñal(ECG, f_alto, f_notch, f_bajo, mostrar_graficas)
%
% Realiza el filtrado de la señal ECG (Paso Alto, Notch y Paso Bajo)
%
% Entradas:
%   ECG: struct con el campo .senyal (2xN) y .fs
%   f_alto: Frecuencia de corte inferior (paso alto) [Predeterminado: 0.8 Hz]
%   f_notch: Frecuencia de filtro notch [Predeterminado: 50 Hz]
%   f_bajo: Frecuencia de corte superior (paso bajo) [Predeterminado: 70 Hz]
%   mostrar_graficas: Booleano para mostrar las respuestas en frecuencia [Predeterminado: true]
%
% Salidas:
%   ECG: struct actualizada con la señal filtrada y metadatos en .filtrado

% Comprobación de si ya está filtrada
if ~isempty(ECG.filtrado{1}{2}) || ~isempty(ECG.filtrado{2}{2}) || ~isempty(ECG.filtrado{3}{2})
    fprintf('La señal ya ha sido filtrada previamente. No se realizan cambios.');
    return;
end

% Frecuencias predeterminadas si no se proporcionan
if nargin < 2 || isempty(f_alto), f_alto = 0.8; end
if nargin < 3 || isempty(f_notch), f_notch = 50; end
if nargin < 4 || isempty(f_bajo), f_bajo = 70; end
if nargin < 5 || isempty(mostrar_graficas), mostrar_graficas = true; end

fs = ECG.fs;
nyquist = fs / 2;

% 1) Filtrado Paso Alto (para eliminar línea base)
[b_hp, a_hp] = butter(4, f_alto / nyquist, 'high');
if mostrar_graficas
    figure
    freqz(b_hp, a_hp, 1024, fs); % Visualizar respuesta en frecuencia
    title(sprintf('Filtro Paso Alto (fc = %.2f Hz)', f_alto),"FontSize",20)
    % xlim([0 10])
end

% 2) Filtrado Paso Bajo (para ruido de alta frecuencia)
[b_lp, a_lp] = butter(4, f_bajo / nyquist, 'low');
if mostrar_graficas
    figure
    freqz(b_lp, a_lp, 1024, fs); % Visualizar respuesta en frecuencia
    title(sprintf('Filtro Paso Bajo (fc = %.2f Hz)', f_bajo),"FontSize",20)
end

% 3) Filtrado Notch (para interferencia de red)
[b_n, a_n] = fnotch(fs, f_notch);
if mostrar_graficas
    figure
    freqz(b_n, a_n, 1024, fs); % Visualizar respuesta en frecuencia
    title(sprintf('Filtro Notch (f_n = %.2f Hz)', f_notch),"FontSize",20)
end

% Aplicar filtros a ambas derivaciones (filtfilt requiere datos en columnas si es matriz)
% ECG.senyal es 2xN -> trasponemos a Nx2 -> filtfilt -> trasponemos a 2xN
senyal_filtrada = ECG.senyal';

% Aplicar secuencialmente
senyal_filtrada = filtfilt(b_hp, a_hp, senyal_filtrada);
senyal_filtrada = filtfilt(b_lp, a_lp, senyal_filtrada);
senyal_filtrada = filtfilt(b_n, a_n, senyal_filtrada);

% Asignar de nuevo a la estructura
ECG.senyal = senyal_filtrada';

% Rellenar ECG.filtrado con los valores usados
ECG.filtrado{1}{2} = f_alto;
ECG.filtrado{2}{2} = f_notch;
ECG.filtrado{3}{2} = f_bajo;

end
