local Game = {}
Game.__index = Game

local COLORS = {'A', 'B', 'C', 'D', 'E', 'F'}
local SIZE = 10

function Game:new()
    local obj = {}
    setmetatable(obj, Game)
    obj.field = {}
    obj.changed = false
    return obj
end

function Game:init()
    math.randomseed(os.time())
    for x = 1, SIZE do
        self.field[x] = {}
        for y = 1, SIZE do
            self.field[x][y] = COLORS[math.random(1, #COLORS)]
        end
    end
    self:remove_initial_matches()
end

function Game:remove_initial_matches()
    local changed
    repeat
        changed = false
        local matches = self:find_matches()
        if #matches > 0 then
            self:remove_crystals(matches)
            self:apply_gravity()
            self:fill_empty_cells()
            changed = true
        end
    until not changed
end

function Game:find_matches()
    local matches = {}
    
    for y = 1, SIZE do
        for x = 1, SIZE - 2 do
            if self.field[x][y] == self.field[x+1][y] and 
               self.field[x][y] == self.field[x+2][y] then
                local match = {x=x, y=y}
                local color = self.field[x][y]
                local length = 3
                
                -- Проверяем, есть ли продолжение
                while x + length <= SIZE and 
                      self.field[x + length][y] == color do
                    length = length + 1
                end
                
                -- Добавляем все кристаллы в совпадение
                for i = 0, length - 1 do
                    table.insert(matches, {x = x + i, y = y})
                end
            end
        end
    end
    
    for x = 1, SIZE do
        for y = 1, SIZE - 2 do
            if self.field[x][y] == self.field[x][y+1] and 
               self.field[x][y] == self.field[x][y+2] then
                local match = {x=x, y=y}
                local color = self.field[x][y]
                local length = 3
                
                -- Проверяем, есть ли продолжение
                while y + length <= SIZE and 
                      self.field[x][y + length] == color do
                    length = length + 1
                end
                
                -- Добавляем все кристаллы в совпадение
                for i = 0, length - 1 do
                    table.insert(matches, {x = x, y = y + i})
                end
            end
        end
    end
    
    return self:remove_duplicates(matches)
end

function Game:remove_duplicates(matches)
    local unique_matches = {}
    local seen = {}
    
    for _, match in ipairs(matches) do
        local key = match.x .. "," .. match.y
        if not seen[key] then
            seen[key] = true
            table.insert(unique_matches, match)
        end
    end
    
    return unique_matches
end

function Game:remove_crystals(matches)
    for _, match in ipairs(matches) do
        self.field[match.x][match.y] = nil
    end
    self.changed = true
end

function Game:apply_gravity()
    for x = 1, SIZE do
        local column = {}
        for y = 1, SIZE do
            if self.field[x][y] then
                table.insert(column, self.field[x][y])
            end
        end
        
        for y = SIZE, 1, -1 do
            if #column > 0 then
                self.field[x][y] = table.remove(column)
            else
                self.field[x][y] = nil
            end
        end
    end
end

function Game:fill_empty_cells()
    for x = 1, SIZE do
        for y = 1, SIZE do
            if not self.field[x][y] then
                self.field[x][y] = COLORS[math.random(1, #COLORS)]
            end
        end
    end
end

function Game:tick()
    self.changed = false
    
    local matches = self:find_matches()
    if #matches > 0 then
        self:remove_crystals(matches)
        self:apply_gravity()
        self:fill_empty_cells()
        return true
    end
    
    return false
end

function Game:move(x, y, direction)
    if x < 0 or x >= SIZE or y < 0 or y >= SIZE then
        return false
    end
    
    local x2, y2 = x, y
    if direction == 'l' then
        x2 = x - 1
    elseif direction == 'r' then
        x2 = x + 1
    elseif direction == 'u' then
        y2 = y - 1
    elseif direction == 'd' then
        y2 = y + 1
    else
        return false
    end
    
    if x2 < 0 or x2 >= SIZE or y2 < 0 or y2 >= SIZE then
        return false
    end
    
    x, y, x2, y2 = x + 1, y + 1, x2 + 1, y2 + 1
    
    local temp = self.field[x][y]
    self.field[x][y] = self.field[x2][y2]
    self.field[x2][y2] = temp
    
    local matches = self:find_matches()
    if #matches == 0 then
        temp = self.field[x][y]
        self.field[x][y] = self.field[x2][y2]
        self.field[x2][y2] = temp
        return false
    end
    
    return true
end

function Game:mix()
    local all_crystals = {}
    for x = 1, SIZE do
        for y = 1, SIZE do
            table.insert(all_crystals, self.field[x][y])
        end
    end
    
    for i = #all_crystals, 2, -1 do
        local j = math.random(i)
        all_crystals[i], all_crystals[j] = all_crystals[j], all_crystals[i]
    end
    
    local index = 1
    for x = 1, SIZE do
        for y = 1, SIZE do
            self.field[x][y] = all_crystals[index]
            index = index + 1
        end
    end
    
    self:remove_initial_matches()
end

function Game:dump()
    io.write("  ")
    for x = 0, SIZE - 1 do
        io.write(x .. " ")
    end
    io.write("\n")
    io.write("  " .. string.rep("- ", SIZE) .. "\n")
    
    for y = 1, SIZE do
        io.write((y - 1) .. "| ")
        for x = 1, SIZE do
            io.write(self.field[x][y] .. " ")
        end
        io.write("\n")
    end
end

function Game:has_possible_moves()
    for x = 1, SIZE do
        for y = 1, SIZE do
            if x < SIZE then
                self.field[x][y], self.field[x+1][y] = self.field[x+1][y], self.field[x][y]
                
                if #self:find_matches() > 0 then
                    self.field[x][y], self.field[x+1][y] = self.field[x+1][y], self.field[x][y]
                    return true
                end
                
                self.field[x][y], self.field[x+1][y] = self.field[x+1][y], self.field[x][y]
            end
            
            if y < SIZE then
                self.field[x][y], self.field[x][y+1] = self.field[x][y+1], self.field[x][y]
                
                if #self:find_matches() > 0 then
                    self.field[x][y], self.field[x][y+1] = self.field[x][y+1], self.field[x][y]
                    return true
                end
                
                self.field[x][y], self.field[x][y+1] = self.field[x][y+1], self.field[x][y]
            end
        end
    end
    
    return false
end

local ConsoleView = {}
ConsoleView.__index = ConsoleView

function ConsoleView:new(game)
    local obj = {}
    setmetatable(obj, ConsoleView)
    obj.game = game
    return obj
end

function ConsoleView:render()
    self.game:dump()
end

function ConsoleView:run()
    print("Добро пожаловать в игру '3 в ряд'!")
    print("Команды:")
    print("  m x y d - сделать ход (x, y - координаты, d - направление: l, r, u, d)")
    print("  q - выход")
    print()
    
    self.game:init()
    self:render()
    
    while true do
        if not self.game:has_possible_moves() then
            print("Нет возможных ходов. Перемешиваем поле...")
            self.game:mix()
            self:render()
        end
        
        io.write("> ")
        local input = io.read()
        
        if input == "q" then
            print("Спасибо за игру!")
            break
        end
        
        local command, x, y, d = input:match("^(%w+)%s+(%d+)%s+(%d+)%s+(%w)$")
        
        if command == "m" then
            x = tonumber(x)
            y = tonumber(y)
            
            if x and y and d then
                if self.game:move(x, y, d) then
                    while self.game:tick() do
                        self:render()
                    end
                    self:render()
                else
                    print("Недопустимый ход!")
                end
            else
                print("Неверный формат команды!")
            end
        else
            print("Неизвестная команда!")
        end
    end
end

local function main()
    local game = Game:new()
    local view = ConsoleView:new(game)
    view:run()
end

if arg and arg[0]:match("match3%.lua$") then
    main()
end

return {
    Game = Game,
    ConsoleView = ConsoleView
}