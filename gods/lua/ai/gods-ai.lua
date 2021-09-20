local huoqiu_skill = {}
huoqiu_skill.name = 'huoqiu'
table.insert(sgs.ai_skills, huoqiu_skill)
huoqiu_skill.getTurnUseCard = function(self)
    if self.player:getMark("@huozhong") >= 2 then
        local card = sgs.Card_Parse("#huoqiu:.:")
        assert(card)
        return card
    end
end
sgs.ai_skill_use_func['#huoqiu'] = function(card, use, self)
    if #self.enemies == 0 then
        return
    end
    if use.to then
        self:sort(self.enemies)
        use.to:append(self.enemies[1])
    end
    use.card = card
end
sgs.ai_use_value['#huoqiu'] = 10
sgs.ai_use_priority['#huoqiu'] = 10
sgs.ai_card_intention['#huoqiu'] = 80
sgs.dynamic_value.damage_card['#huoqiu'] = true

function huodun_damage_effect(self, to, nature, from)
    if to:getMark("@huodun") > 0 and to:hasSkill('huodun') and nature == sgs.DamageStruct_Fire then
        return false
    end
    return true
end
table.insert(sgs.ai_damage_effect, huodun_damage_effect)
function shengdun_damage_effect(self, to, nature, from)
    if to:getMark("@shengdun") > 1 and to:hasSkill('shengdun') then
        return false
    end
    return true
end
table.insert(sgs.ai_damage_effect, shengdun_damage_effect)

sgs.ai_skill_choice['haoxue'] = function(self, choices, data)
    local choice_table = choices:split("+")
    local black_table = {
        'benghuai',
        'baoling',
        'shiyong',
        'kurou',
        'taoluan',
        'huisheng',
        'wushen',
        'mobilejinjiu',
        'jinjiu',
        'spjili',
        'wumou',
        'lilyu',
        'tenyearyaowu',
        'yaowu',
        'shiyong',
        'tenyearchouhai',
        'ranshang',
        'wuyan',
        'noswuyan',
        'jueqing',
        'sizhan',
        'shenli',
    }
    for _, choice in ipairs(choice_table) do
        if not table.contains(black_table, choice) then
            return choice
        end
    end
    return choice_table[1]
end
