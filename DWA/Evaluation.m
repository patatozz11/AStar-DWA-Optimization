function [evalDB,trajDB]=Evaluation(x,Vr,goal,ob,R,model,evalParam)
    evalDB=[];
    trajDB=[];
    predictDT = evalParam(5); 
    
    % DWA 核心循环
    for vt=Vr(1):model(5):Vr(2) 
        for ot=Vr(3):model(6):Vr(4) 
            [xt,traj]=GenerateTrajectory(x,vt,ot,predictDT);   
            
            heading = CalcHeadingEval(xt,goal); 
            dist    = CalcDistEval(xt,ob,R);       
            vel     = abs(vt); 
            
            % === 【修正 1】 严格对应论文 Eq(10) ===
            % 论文中平滑度是航向角变化累加。
            % 在 DWA 预测周期内，ot (角速度) 是恒定的。
            % 因此：平滑代价直接正比于 abs(ot)。
            % 这样计算既极其快速，又完全符合物理意义。
            smooth  = abs(ot); 
            
            stopDist=CalcBreakingDist(vel,model); 
            
            if dist>stopDist 
                % 存入数据: [vt, ot, heading, dist, vel, smooth_cost]
                evalDB=[evalDB; [vt ot heading dist vel smooth]]; 
                trajDB=[trajDB; traj]; 
            end
        end
    end
end

function stopDist=CalcBreakingDist(vel,model)  
    % 根据运动学模型计算制动距离  
    global dt;  
    stopDist=0;  
    while vel>0  
        stopDist=stopDist+vel*dt; 
        vel=vel-model(3)*dt; % model(3)为加速度
    end  
end

function dist=CalcDistEval(x,ob,R)  
    % 障碍物距离评价函数：越远越好
    dist=100;  
    for io=1:length(ob(:,1))  
        disttmp=norm(ob(io,:)-x(1:2)')-R;
        if dist>disttmp% 找到离最近障碍物的距离  
            dist=disttmp;  
        end  
    end  
    % 限制最大值，防止远处的障碍物权重过大
    if dist>=R  
        dist=R;  
    end  
end

function heading=CalcHeadingEval(x,goal)  
    % Heading评价函数：车头朝向目标越近越好
    theta=toDegree(x(3));                                % 当前朝向  
    goalTheta=toDegree(atan2(goal(2)-x(2),goal(1)-x(1)));% 目标点方位  
      
    if goalTheta>theta  
        targetTheta=goalTheta-theta; 
    else  
        targetTheta=theta-goalTheta;
    end  
    heading=180-targetTheta; % 误差越小，分数越高
end

function smoothCost = CalcSmoothEval(traj)
    % 计算路径的平滑代价（平均转角弧度）
    n = size(traj, 1);
    if n < 3
        smoothCost = 0; return;
    end
    
    vecs = diff(traj); 
    angles = atan2(vecs(:,2), vecs(:,1));
    angle_diff = diff(angles);
    
    % 处理角度跳变 [-pi, pi]
    angle_diff = atan2(sin(angle_diff), cos(angle_diff));
    
    % 取平均转角的绝对值 (值越小越平滑)
    smoothCost = mean(abs(angle_diff));
end

function degree = toDegree(radian)    
    degree = radian/pi*180; 
end

