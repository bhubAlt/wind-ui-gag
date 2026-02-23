local M = {}

M.isSafeToPickPlace = true


function M.init(WindUI, beastHubNotify, Window, myFunctions)

    local player = game.Players.LocalPlayer
    local character = player.Character or player.CharacterAdded:Wait()
    local Humanoid = character:WaitForChild("Humanoid")
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")

    local Main = Window:Tab({
        Title = "Main",
        Icon = "house",
        Locked = false,
    })

    -- ================= PLAYER SECTION =================
    Main:Section({Title = "Player"})
    Main:Paragraph({
        Title = "Shortcut Key = H",
        Desc = "Press H in keyboard to hide/unhide script interface"
    })

    -- Walk Speed
    local walkSpeedValue = 20
    local Slider_walkSpeed = Main:Slider({
        Title = "Walk Speed",
        Min = 20,
        Max = 100,
        Default = 20,
        Step = 1,
        Callback = function(Value)
            walkSpeedValue = Value
            if character and character:FindFirstChildOfClass("Humanoid") then
                character:FindFirstChildOfClass("Humanoid").WalkSpeed = Value
            end
        end
    })

    -- Jump Power
    local Slider_jumpPower = Main:Slider({
        Title = "Jump Power",
        Min = 50,
        Max = 200,
        Default = 50,
        Step = 5,
        Callback = function(Value)
            Humanoid.JumpPower = Value
        end
    })

    -- Infinite Jump
    local infiniteJumpConnection
    Main:Toggle({
        Title = "Infinite jump",
        Default = false,
        Callback = function(enabled)
            if enabled then
                if not infiniteJumpConnection then
                    infiniteJumpConnection = UserInputService.JumpRequest:Connect(function()
                        local char = player.Character
                        if char and char:FindFirstChildOfClass("Humanoid") then
                            char.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                        end
                    end)
                end
            else
                if infiniteJumpConnection then
                    infiniteJumpConnection:Disconnect()
                    infiniteJumpConnection = nil
                end
            end
        end
    })

    -- ================= FLY SYSTEM =================
    local flying = false
    local speed = 50
    local bodyVelocity
    local bodyVelocityConnection

    local moveDir = {W=false,A=false,S=false,D=false}
    local upDown = {Space=false}

    -- Dash
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.LeftShift then
            speed = 150
            player.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = 100
        end
    end)

    UserInputService.InputEnded:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.LeftShift then
            speed = 50
            player.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = walkSpeedValue
        end
    end)

    -- Movement tracking
    UserInputService.InputBegan:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.W then moveDir.W = true end
        if input.KeyCode == Enum.KeyCode.A then moveDir.A = true end
        if input.KeyCode == Enum.KeyCode.S then moveDir.S = true end
        if input.KeyCode == Enum.KeyCode.D then moveDir.D = true end
        if input.KeyCode == Enum.KeyCode.Space then upDown.Space = true end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.W then moveDir.W = false end
        if input.KeyCode == Enum.KeyCode.A then moveDir.A = false end
        if input.KeyCode == Enum.KeyCode.S then moveDir.S = false end
        if input.KeyCode == Enum.KeyCode.D then moveDir.D = false end
        if input.KeyCode == Enum.KeyCode.Space then upDown.Space = false end
    end)

    -- Fly Toggle
    local Toggle_fly = Main:Toggle({
        Title = "Fly",
        Default = false,
        Callback = function(state)
            flying = state
            local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            local cam = workspace.CurrentCamera

            if flying then
                bodyVelocity = Instance.new("BodyVelocity")
                bodyVelocity.MaxForce = Vector3.new(1e5,1e5,1e5)
                bodyVelocity.Velocity = Vector3.new(0,0,0)
                bodyVelocity.Parent = hrp

                bodyVelocityConnection = RunService.RenderStepped:Connect(function()
                    if not flying then return end
                    local moveVec = Vector3.new()
                    local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

                    if not isMobile then
                        if moveDir.W then moveVec += cam.CFrame.LookVector end
                        if moveDir.S then moveVec -= cam.CFrame.LookVector end
                        if moveDir.D then moveVec += cam.CFrame.RightVector end
                        if moveDir.A then moveVec -= cam.CFrame.RightVector end
                        if upDown.Space then moveVec += Vector3.new(0,1,0) end
                    end

                    if moveVec.Magnitude > 0 then
                        bodyVelocity.Velocity = moveVec.Unit * speed
                    else
                        bodyVelocity.Velocity = Vector3.new(0,0,0)
                    end
                end)
            else
                if bodyVelocity then bodyVelocity:Destroy() end
                if bodyVelocityConnection then bodyVelocityConnection:Disconnect() end
            end
        end
    })

    Main:Paragraph({
        Title = "Dash",
        Desc = "F key shortcut for Fly. Left Shift key to Dash while Walking or Flying."
    })

    -- ================= SERVER SECTION =================
    Main:Divider()
    Main:Section({Title = "Server"})

    Main:Button({
        Title = "Instant rejoin",
        Callback = function()
            myFunctions.delayedRejoin(.1)
        end
    })

    local rejoinDelayValue = ""

    local input_rejoinDelay = Main:Input({
        Title = "Auto Rejoin Delay",
        Placeholder = "seconds",
        Default = "",
        Callback = function(Text)
            rejoinDelayValue = Text
        end
    })

    local autoRejoinEnabled = false

    Main:Toggle({
        Title = "Enable Auto Rejoin",
        Default = false,
        Callback = function(Value)
            autoRejoinEnabled = Value
            if autoRejoinEnabled then
                local delaySec = tonumber(rejoinDelayValue)
                if delaySec and delaySec > 0 then
                    myFunctions.delayedRejoin(delaySec)
                end
            end
        end
    })

    Main:Paragraph({
        Title = "Note:",
        Desc = "Auto rejoin will activate continuously upon game rejoin unless you turn it off."
    })

    Main:Divider()

    -- F shortcut for fly
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.F then
            Toggle_fly:Set(not flying)
        end
    end)

    -- Noclip enforcement
    RunService.Stepped:Connect(function()
        if flying and character then
            myFunctions.setNoclip(true)
        end
    end)

end

return M