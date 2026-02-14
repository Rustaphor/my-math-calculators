% Скрипт введение данных в среду MATLAB по растровой картинке графика.
% График должен быть подготовлен в графическом редакторе и соответствовать
% масштабу осей для ручного снятия точек. Подробности в статье ниже
% https://www.mathworks.com/matlabcentral/answers/269694-how-to-plot-some-points-on-an-image


% x = linspace(0,100);
% y = 4*sin(x);
% loglog([100,2]);
% % xlim([10 1000]);
% % ylim([0 4]);
% axis([10 1000 0 4]);


% image([10 1000],[0 4],imr);
% gi = gca;

% Inputs:
fimg = 'plotgraph1.jpg';    % Имя файла картинки графика
xlim = logspace(1,3,18);    % Масштаб по оси X логарифмический (10^1 до 10^3, 18 срезов)
                            % при логарифмическом масштабе, необходимо в
                            % параметрах axes прописать ___'XScale','log'___
                                
ylim = 0:0.5:4;             % Масштаб по оси Y

%% Main
clf;
hImg = image(imread(fimg)); axis('fill','off');
hImg.AlphaData = 0.5;               % настройка прозрачности изображения [0.1...1]

hDigitizer = axes('Color','none',...
                  'XLim',[xlim(1) xlim(end)],'XScale','log', ...
                  'YLim',[ylim(1) ylim(end)],'YScale','linear',...
                  'Position',hImg.Parent.Position);

uistack(hDigitizer,"top"); 
grid on;
hold on;

[X,Y] = ginput; % Click on points, and then hit ENTER to finish
scatter(X,Y,'o','r',"filled");

% Вывод результирующей матрицы точек
disp([X,Y]);
% save myplot.mat X Y;      % Вывод точек в файл MAT




