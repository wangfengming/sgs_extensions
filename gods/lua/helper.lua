helper = {}

function helper.CreateViewAsSkill(spec)
    return sgs.CreateViewAsSkill({
        name = spec.name,
        n = spec.n or 0,
        view_filter = spec.n ~= nil and function(self, selected, to_select)
            return #selected < spec.n
        end or nil,
        view_as = spec.view_as or function(self, cards)
            if spec.n ~= nil and #cards < spec.n then
                return
            end
            local vsCard = spec.card:clone()
            vsCard:setSkillName(self:objectName())
            for _, card in ipairs(cards) do
                vsCard:addSubcard(card:getId())
            end
            return vsCard
        end,
        enabled_at_play = spec.enabled_at_play or function(self, player)
            if spec.markName then
                if player:getMark(spec.markName) < (spec.mark or 1) then
                    return false
                end
            end
            if not spec.markName or spec.useTimes then
                return player:usedTimes('#' .. spec.card:objectName()) < (spec.useTimes or 1)
            end
            return true
        end,
    })
end
function helper.CreateJudge(spec)
    local judge = sgs.JudgeStruct()
    judge.pattern = spec.pattern
    if spec.good == nil then
        judge.good = false
    else
        judge.good = spec.good
    end
    judge.reason = spec.reason
    judge.who = spec.who
    return judge
end
function helper.CreateDamage(spec)
    local damage = sgs.DamageStruct()
    damage.card = spec.card
    damage.damage = spec.damage
    damage.from = spec.from
    damage.to = spec.to
    damage.nature = spec.nature
    return damage
end
function helper.AddGlobalSkills(stable)
    local skills = sgs.SkillList()
    for sn, s in pairs(stable) do
        if not sgs.Sanguosha:getSkill(sn) then
            skills:append(s)
        end
    end
    sgs.Sanguosha:addSkills(skills)
end

-- 觉醒提示
function helper.sendWakeLog(player, name)
    local log = sgs.LogMessage()
    log.type = '#Wake'
    log.from = player
    log.arg = name
    player:getRoom():sendLog(log)
end

function helper.sendGainMaxHpLog(player, count)
    local log = sgs.LogMessage()
    log.type = '#GainMaxHp'
    log.from = player
    log.arg = ('%d'):format(count or 1)
    player:getRoom():sendLog(log)
end

function helper.gainMaxHp(player, count)
    count = count or 1
    local room = player:getRoom()
    room:setPlayerProperty(player, 'maxhp', sgs.QVariant(player:getMaxHp() + count))
    helper.sendGainMaxHpLog(player, count)
end

function helper.sendLog(room, arg)
    local log = sgs.LogMessage()
    log.type = '#Log'
    log.arg = arg
    room:sendLog(log)
end

function helper.max(a, b)
    if a < b then
        return b
    end
    return a
end

function helper.min(a, b)
    if a > b then
        return b
    end
    return a
end

function helper.getUseOrRespondCard(event, data)
    if event == sgs.CardUsed or event == sgs.PreCardUsed then
        local use = data:toCardUse()
        return use.card
    elseif event == sgs.CardResponded then
        local resp = data:toCardResponse()
        return resp.m_card
    end
end
