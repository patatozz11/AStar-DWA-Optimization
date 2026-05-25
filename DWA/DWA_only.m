function traj = DWA_only(obs_Static, moveobs_trajectory, start, goal, Kinematic, evalParam)
    %% 1. 初始化参数
    global dt;     
    obstacleR = 0.5; 
    
    % 初始化状态 x=[x, y, yaw, v, w]
    init_theta = atan2(goal(2)-start(2), goal(1)-start(1));
    x = [start(1), start(2), init_theta, 0, 0]';
    
    traj = x(1:2)'; 
    obsMove_num = size(moveobs_trajectory, 1);
    
    %% 2. 绘图准备
    h_robot = plot(x(1)+0.5, x(2)+0.5, 'bo', 'MarkerFaceColor', 'b', 'MarkerSize', 6);
    h_arrow = quiver(x(1)+0.5, x(2)+0.5, 0.5*cos(x(3)), 0.5*sin(x(3)), 'b', 'LineWidth', 2);
    h_dyn_fill = fill([0 0 0 0], [0 0 0 0], 'y', 'EdgeColor', 'k');
    h_trail = plot(x(1)+0.5, x(2)+0.5, 'b.', 'MarkerSize', 2);    
    h_green_lines = [];

    %% === 【新增】数据记录数组 ===
    % 用于存储每一时刻的 [时间, 线速度, 角速度, 航向角]
    hist_time = [];
    hist_v = [];
    hist_w = [];
    hist_theta = [];
    tic;
    
    %% 3. 仿真主循环
    MaxSteps = 5000;
    
    for i = 1:MaxSteps
        % --- A. 获取动态障碍物 ---
        curr_dyn_obs = [];
        if obsMove_num > 0
            idx = min(i, obsMove_num);
            curr_dyn_obs = moveobs_trajectory(idx, :);
            cx = curr_dyn_obs(1); cy = curr_dyn_obs(2);
            set(h_dyn_fill, 'XData', [cx, cx+1, cx+1, cx], 'YData', [cy, cy, cy+1, cy+1]);
        end
        
        % --- B. 障碍物融合 ---
        obstacle = [obs_Static; curr_dyn_obs];
        
        % --- C. DWA 核心计算 ---
        [u, traj_candidates] = DynamicWindowApproach(x, Kinematic, goal, evalParam, obstacle, obstacleR);
        
        % --- D. 运动更新 ---
        x = f(x, u);
        traj = [traj; x(1:2)'];
        
        % === 【新增】记录当前状态数据 ===
        hist_time = [hist_time; i * dt];     % 记录当前时间
        hist_v = [hist_v; x(4)];             % 记录线速度 v
        hist_w = [hist_w; x(5)];             % 记录角速度 w
        hist_theta = [hist_theta; x(3)];     % 记录航向角 theta
        
        % --- E. 绘图更新 ---
        delete(h_green_lines); 
        h_green_lines = [];
        if ~isempty(traj_candidates)
            for it = 1 : size(traj_candidates, 1)/5
                ind = 1 + (it-1)*5;
                px = traj_candidates(ind, :) + 0.5;   
                py = traj_candidates(ind+1, :) + 0.5; 
                h_line = plot(px, py, '-g', 'LineWidth', 1.5);
                h_green_lines = [h_green_lines; h_line]; 
            end
        end
        set(h_robot, 'XData', x(1)+0.5, 'YData', x(2)+0.5);
        set(h_arrow, 'XData', x(1)+0.5, 'YData', x(2)+0.5, 'UData', cos(x(3)), 'VData', sin(x(3)));
        set(h_trail, 'XData', traj(:,1)+0.5, 'YData', traj(:,2)+0.5);
        
        drawnow limitrate;
        
        % --- F. 判断到达终点 ---
        dist_to_final_goal = sqrt((x(1)-goal(1))^2 + (x(2)-goal(2))^2);
        if dist_to_final_goal < 0.5
            real_navigation_time = i * dt; 
            % 计算路径长度 
            % diff(traj) 计算相邻两点的差值 (dx, dy)
            % .^2 平方 -> sum(..., 2) 行求和 -> sqrt 开根号 -> 得到每一步的距离
            % sum(...) 把所有步的距离加起来 -> 得到总长度
            path_length = sum(sqrt(sum(diff(traj).^2, 2)));
            disp(['到达终点!']);
            disp(['实际航行时间: ', num2str(real_navigation_time), ' s']); 
            disp(['实际路径长度: ', num2str(path_length), ' m']);  % <--- 显示长度
            disp(['程序计算耗时: ', num2str(toc), ' s']);            
            break;
        end
    end 
end


