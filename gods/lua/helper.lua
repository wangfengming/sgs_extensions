function CreateViewAsSkill(spec)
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
function CreateJudge(spec)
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
function CreateDamage(spec)
    local damage = sgs.DamageStruct()
    damage.card = spec.card
    damage.damage = spec.damage
    damage.from = spec.from
    damage.to = spec.to
    damage.nature = spec.nature
    return damage
end
function AddGlobalSkills(stable)
    local skills = sgs.SkillList()
    for sn, s in pairs(stable) do
        if not sgs.Sanguosha:getSkill(sn) then
            skills:append(s)
        end
    end
    sgs.Sanguosha:addSkills(skills)
end
