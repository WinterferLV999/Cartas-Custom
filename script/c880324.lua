local s,id=GetID()
function s.initial_effect(c)
	Fusion.AddProcMix(c,true,true,15610297)
	Fusion.AddContactProc(c,s.contactfilter,s.contactop,s.splimit,nil,SUMMON_TYPE_FUSION)
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_FREE_CHAIN)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCountLimit(1,{id,1})
	e2:SetCost(s.spcost)
	e2:SetTarget(s.sptg)
	e2:SetOperation(s.spop)
	e2:SetHintTiming(0,TIMING_STANDBY_PHASE|TIMING_MAIN_END|TIMINGS_CHECK_MONSTER_E)
	c:RegisterEffect(e2)
	--Check if a non-Fusion Monster is Special Summoned from the Extra Deck
	Duel.AddCustomActivityCounter(id,ACTIVITY_SPSUMMON,function(c)
		return not c:IsSummonLocation(LOCATION_EXTRA) or c:IsType(TYPE_FUSION)
	end)
end
s.listed_names={15610297}
function s.splimit(e,se,sp,st)
	return not e:GetHandler():IsLocation(LOCATION_EXTRA)
end
function s.contactfilter(tp)
	return Duel.GetMatchingGroup(function(tc)
		return tc:IsCode(15610297) and tc:IsFaceup() and tc:IsCanBeFusionMaterial(nil,tp)
	end,tp,LOCATION_MZONE,0,nil)
end
function s.contactop(g,tp,c)
	if not g or #g==0 then return end
	local tc=g:GetFirst()
	while tc do
		if tc:GetOverlayCount()~=0 then
			Duel.SendtoGrave(tc:GetOverlayGroup(),REASON_RULE)
		end
		tc=g:GetNext()
	end
	c:SetMaterial(g)
	Duel.Overlay(c,g)
end

function s.spcost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return Duel.GetCustomActivityCount(id,tp,ACTIVITY_SPSUMMON)==0 and c:IsAbleToExtraAsCost() end
	--You cannot Special Summon from the Extra Deck the turn you activate this effect, except Fusion Monsters
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,2))
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_OATH+EFFECT_FLAG_CLIENT_HINT)
	e1:SetCode(EFFECT_CANNOT_SPECIAL_SUMMON)
	e1:SetTargetRange(1,0)
	e1:SetTarget(function(e,c)
		return c:IsLocation(LOCATION_EXTRA) and not c:IsType(TYPE_FUSION)
	end)
	e1:SetReset(RESET_PHASE|PHASE_END)
	Duel.RegisterEffect(e1,tp)
	--Guardamos las cartas acopladas antes de enviar el monstruo al Extra Deck como coste
	local mg=c:GetOverlayGroup()
	if #mg>0 then
		mg:KeepAlive()
		e:SetLabelObject(mg)
	else
		e:SetLabelObject(nil)
	end
	Duel.SendtoDeck(c,nil,SEQ_DECKSHUFFLE,REASON_COST)
end

function s.setfilter(c)
	return c:IsSetCard(0xe3) and c:IsType(TYPE_SPELL+TYPE_TRAP) and c:IsSSetable()
end

function s.ovspfilter(c,e,tp)
	return c:IsCanBeSpecialSummoned(e,0,tp,true,false)
end

function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then
		return Duel.IsExistingMatchingCard(s.setfilter,tp,LOCATION_DECK+LOCATION_GRAVE,0,1,nil)
			and Duel.GetMZoneCount(tp,c)>0
	end
	Duel.SetPossibleOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_REMOVED+LOCATION_GRAVE+LOCATION_OVERLAY)
end

function s.spop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local mg=e:GetLabelObject()
	e:SetLabelObject(nil)

	-- 1. Colocar 1 Mágica o Trampa "Cubic" desde el Deck o Cementerio
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SET)
	local sg=Duel.SelectMatchingCard(tp,s.setfilter,tp,LOCATION_DECK+LOCATION_GRAVE,0,1,1,nil)
	local set_ok=false
	if #sg>0 then
		local tc=sg:GetFirst()
		if Duel.SSet(tp,tc)>0 then
			set_ok=true
			-- Se puede activar ese mismo turno si es Mágica Rápida o Trampa
			if tc:IsType(TYPE_QUICKPLAY) then
				local e1=Effect.CreateEffect(c)
				e1:SetDescription(aux.Stringid(id,3))
				e1:SetType(EFFECT_TYPE_SINGLE)
				e1:SetProperty(EFFECT_FLAG_SET_AVAILABLE)
				e1:SetCode(EFFECT_QP_ACT_IN_SET_TURN)
				e1:SetReset(RESET_EVENT|RESETS_STANDARD)
				tc:RegisterEffect(e1)
			elseif tc:IsType(TYPE_TRAP) then
				local e1=Effect.CreateEffect(c)
				e1:SetDescription(aux.Stringid(id,3))
				e1:SetType(EFFECT_TYPE_SINGLE)
				e1:SetProperty(EFFECT_FLAG_SET_AVAILABLE)
				e1:SetCode(EFFECT_TRAP_ACT_IN_SET_TURN)
				e1:SetReset(RESET_EVENT|RESETS_STANDARD)
				tc:RegisterEffect(e1)
			end
			-- Se destierra cuando deje el campo
			local e2=Effect.CreateEffect(c)
			e2:SetDescription(3300)
			e2:SetType(EFFECT_TYPE_SINGLE)
			e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_CLIENT_HINT)
			e2:SetCode(EFFECT_LEAVE_FIELD_REDIRECT)
			e2:SetValue(LOCATION_REMOVED)
			e2:SetReset(RESET_EVENT|RESETS_REDIRECT)
			tc:RegisterEffect(e2)
		end
	end

	-- 2. Invocar de Modo Especial los monstruos que estaban acoplados
	if not mg then return end
	local ovg=mg:Filter(s.ovspfilter,nil,e,tp)
	mg:DeleteGroup()
	if #ovg==0 then return end

	local ft=Duel.GetLocationCount(tp,LOCATION_MZONE)
	if ft<=0 then return end
	if Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then ft=1 end

	if set_ok then Duel.BreakEffect() end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local spg=ovg:Select(tp,1,math.min(#ovg,ft),nil)
	if #spg>0 then
		Duel.SpecialSummon(spg,0,tp,tp,true,false,POS_FACEUP)
	end
end