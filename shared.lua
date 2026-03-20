ENT.Base = "lvs_base_wheeldrive_trailer"

ENT.PrintName = "[LVS] Phalanx CIWS"
ENT.Author = "Shermann Wolf"
ENT.Information = "Light Anti-Aircraft Cannon"
ENT.Category = "SW Weapons Factory"

ENT.Spawnable			= true
ENT.AdminSpawnable		= false

ENT.MDL = "models/sw/ground/phalanx/phalanx.mdl"
ENT.AITEAM = 2

ENT.MaxHealth = 500
ENT.PhysicsWeightScale = 1
ENT.PhysicsMass = 5420

local DefMats = {}
local DefClrs = {}
local ColorTab = 
{
	[ "$pp_colour_addr" ] 		= -.3,
	[ "$pp_colour_addg" ] 		= -.4,
	[ "$pp_colour_addb" ] 		= -.4,
	[ "$pp_colour_brightness" ] 	= .1,
	[ "$pp_colour_contrast" ] 	= 1,
	[ "$pp_colour_colour" ] 	= 0,
	[ "$pp_colour_mulr" ] 		= 0,
	[ "$pp_colour_mulg" ] 		= 0,
	[ "$pp_colour_mulb" ] 		= 0,
}	
local colBlack = Color( 0, 0, 0, 255 )
local pairs = pairs
local string = string
local render = render
local DoXRay = false
local function XRayMat()
	for k,v in pairs( ents.GetAll() ) do					
		if string.sub( (v:GetModel() or "" ), -3) == "mdl" then						
			local r = v:GetColor().r
			local g = v:GetColor().g
			local b = v:GetColor().b
			local a = v:GetColor().a
			if (a > 0) then								
				local entmat = v:GetMaterial()					
				if v:IsNPC() or v:IsPlayer() then								
					if not (r == 255 and g == 255 and b == 255 and a == 255) then
						DefClrs[ v ] = Color( r, g, b, a )
						v:SetColor(Color(255,255,255,255))
					end									
					if entmat ~= "xray/living" then
						DefMats[ v ] = entmat
						v:SetMaterial( "xray/living" )
					end
					
				else
					if not (r == 255 and g == 255 and b == 255 and a == 255) then
						DefClrs[ v ] = Color( r, g, b, a )
						v:SetColor(Color(255,255,255,255))
					end									
					if entmat ~= "xray/prop" then
						DefMats[ v ] = entmat
						v:SetMaterial( "xray/living" )
					end					
				end
			end							
		end					
	end							
end		
local function XRayFX() 
	DrawColorModify( ColorTab ) 
	DrawBloom(0,1,1,1,0,0,0,0,0 )
	DrawSobel( 0.25 )
	DrawMotionBlur(FrameTime() * 30, 0.5, 0.05)
	DrawBokehDOF( 0.75, 1, 5 )
end

function ENT:OnSetupDataTables()
	self:AddDT( "Bool", "FLIR" )

	hook.Add( "LVS.PlayerLeaveVehicle", "ExitFLIR", function( ply, veh )
		if veh == self then
			hook.Remove( "RenderScene", "XRay_ApplyMats" )
			hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
			DoXRay = false
			for ent,mat in pairs( DefMats ) do
				if ent:IsValid() then
					ent:SetMaterial( mat )
				end
			end			
			for ent,clr in pairs( DefClrs ) do
				if ent:IsValid() then
					ent:SetRenderMode(RENDERMODE_TRANSALPHA)
					ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
				end
			end			
			DefMats = {}
			DefClrs = {}
		end
	end )
end

function ENT:InitWeapons()
	local flir = {}
	flir.Icon = Material("lvs/weapons/light.png")
	flir.Ammo = -1
	flir.Delay = 0
	flir.HeatRateUp = 0
	flir.HeatRateDown = 0
	flir.UseableByAI = false
	flir.StartAttack = function( ent )
		if self:GetFLIR() then
			self:SetFLIR(false)
			self:EmitSound("sw/misc/switch_off.mp3")
			self:EmitSound("sw/misc/nv_off.wav")
		else
			self:SetFLIR(true)
			self:EmitSound("sw/misc/switch_on.mp3")
			self:EmitSound("sw/misc/nv_on.wav")			
		end
	end
	flir.HudPaint = function( ent, X, Y, ply )
		local ID = ent:LookupAttachment( "muzzle" )
		local Attachment = ent:GetAttachment( ID )

		if Attachment then
			local tr = util.TraceLine( {
				start = Attachment.Pos,
				endpos = Attachment.Pos + Attachment.Ang:Forward() * 500000,
				filter = ent:GetCrosshairFilterEnts()
			} )

			local Crosshair = tr.HitPos:ToScreen() 

			ent:PaintCrosshairOuter( Crosshair, Color(255,255,255,255) )
			ent:PaintCrosshairCenter( Crosshair, Color(255,255,255,255) )

			ent:LVSPaintHitMarker( Crosshair )

			if not ent:GetDriverSeat():GetThirdPersonMode() then
				if ply:lvsKeyDown("ZOOM") then
					local zoom_mat = Material( "models/sw/shared/sights/22" )
					local X = ScrW() * 0.5
					local Y = ScrH() * 0.5
					if self:GetFLIR() then
						local noise_mat = Material( "models/sw/shared/noise" )
						surface.SetDrawColor( Color(255,255,255,255) )
						surface.SetMaterial( noise_mat ) 
						surface.DrawTexturedRectRotated( X, Y, ScrW(), ScrH()*1.75, 0 )
					end
					surface.SetDrawColor( Color(255,255,255,255) )
					surface.SetMaterial( zoom_mat ) 
					surface.DrawTexturedRectRotated( X, Y, ScrW(), ScrH()*1.75, 0 )

					trtab = {}
					trtab.start = Attachment.Pos
					trtab.endpos = (Attachment.Pos + Attachment.Ang:Forward() * 900000)
					trtab.filter = self
					local tr = util.TraceLine(trtab)
					local range = (math.ceil(100*(tr.StartPos:Distance(tr.HitPos)*0.024))/100)
					if tr.HitSky then
						range = "-"
					else
						range = range.."m"
					end
					surface.SetTextColor( 255, 255, 255, 255 )
					surface.SetTextPos( (ScrW()*0.475), (ScrH()/1.75) )
					surface.SetFont("sw_digital")
					surface.DrawText( "RANGE: "..range )

					if IsValid(ent:GetDriverSeat():GetDriver()) then
						if not ent:GetDriverSeat():GetThirdPersonMode() then	
							if self:GetFLIR() then	
								hook.Add( "RenderScene", "XRay_ApplyMats", XRayMat )
								hook.Add( "RenderScreenspaceEffects", "XRay_RenderModify", XRayFX )
						
								DoXRay = true
							else
								hook.Remove( "RenderScene", "XRay_ApplyMats" )
								hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
								DoXRay = false
								for ent,mat in pairs( DefMats ) do
									if ent:IsValid() then
										ent:SetMaterial( mat )
									end
								end				
								for ent,clr in pairs( DefClrs ) do
									if ent:IsValid() then
										ent:SetRenderMode(RENDERMODE_TRANSALPHA)
										ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
									end
								end
								DefMats = {}
								DefClrs = {}
							end
						else
							hook.Remove( "RenderScene", "XRay_ApplyMats" )
							hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
							DoXRay = false
							for ent,mat in pairs( DefMats ) do
								if ent:IsValid() then
									ent:SetMaterial( mat )
								end
							end			
							for ent,clr in pairs( DefClrs ) do
								if ent:IsValid() then
									ent:SetRenderMode(RENDERMODE_TRANSALPHA)
									ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
								end
							end			
							DefMats = {}
							DefClrs = {}
						end
					end
				else
					hook.Remove( "RenderScene", "XRay_ApplyMats" )
					hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
					DoXRay = false
					for ent,mat in pairs( DefMats ) do
						if ent:IsValid() then
							ent:SetMaterial( mat )
						end
					end			
					for ent,clr in pairs( DefClrs ) do
						if ent:IsValid() then
							ent:SetRenderMode(RENDERMODE_TRANSALPHA)
							ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
						end
					end			
					DefMats = {}
					DefClrs = {}
				end
			else
				hook.Remove( "RenderScene", "XRay_ApplyMats" )
				hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
				DoXRay = false
				for ent,mat in pairs( DefMats ) do
					if ent:IsValid() then
						ent:SetMaterial( mat )
					end
				end			
				for ent,clr in pairs( DefClrs ) do
					if ent:IsValid() then
						ent:SetRenderMode(RENDERMODE_TRANSALPHA)
						ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
					end
				end			
				DefMats = {}
				DefClrs = {}
			end

			self:LVSPaintHitMarker( Crosshair )
		end

		local radar = {}
		radar.scale = ScrH()/4 -- 4 is scale
		radar.OffsetX = 16
		radar.OffsetY = ScrH()/3
		radar.x = ScrW()-radar.scale-radar.OffsetX
		radar.y = ScrH()-radar.scale-radar.OffsetY
		radar.radius = 35000
		radar.ping_colour = Color(0,255,0,255)
	
		self.NextPing = self.NextPing or 0
		local curtime = CurTime()
		local Pings = {}
		local vertices = {}
		for i=1,65 do
			local shift = math.fmod(CurTime()*0,360)
			local sizescale = 1
			local tab = {}
			tab.x = radar.x+radar.scale/2 + math.cos(math.rad((360/64)*i+shift)) * radar.scale/2 * 1
			tab.y = radar.y+radar.scale/2 + math.sin(math.rad((360/64)*i+shift)) * radar.scale/2 * 1
			tab.u = 0
			tab.v = 0
			table.insert(vertices,tab)
		end
		surface.SetTexture(surface.GetTextureID("vgui/white"))
		surface.SetDrawColor(0,100,0,255)
		surface.DrawPoly(vertices)
		draw.RoundedBox( 0, radar.x+radar.scale/2, radar.y, 1, radar.scale, Color(0,255,0,255) )
		draw.RoundedBox( 0, radar.x, radar.y+radar.scale/2, radar.scale, 1, Color(0,255,0,255) )
	
		for i, v in ipairs(ents.GetAll()) do
			local vdiff = v:GetPos()-self:GetPos()
			local dummy = nil
			if (vdiff:Length() > radar.radius) then dummy = nil else
				if (((v.LFS and v:GetEngineActive()) or (v.LVS and (v:GetVehicleType() == "helicopter" or v:GetVehicleType() == "plane")) or (v.isWacAircraft and v.active))) and v != self then
					table.insert(Pings,v)
				end
				if (v.Fired or v.IsRocket or v.Armed or v.Burnt) and v != self then
					table.insert(Pings,v)
				end
			end
		end
		for k, v in pairs( ents.FindByClass( "gtav_cm_flare" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "sw_flr" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "sw_flare_v3" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "misc_flare" ) ) do
			table.insert(Pings,v)
		end
	
		local count = table.Count(Pings)
		if ( count > 0 ) then
			for k,v in ipairs(Pings) do
				radar.ping_colour = Color(255,255,0,255)
	
				local cx = radar.x+radar.scale/2
				local cy = radar.y+radar.scale/2
				local vdiff = v:GetPos()-self:GetPos()
		
				local ID = self:LookupAttachment( "view" )
				local Attachment = self:GetAttachment( ID )
				px = (vdiff.x/radar.radius)
				py = (vdiff.y/radar.radius)
				z = math.sqrt( px*px + py*py )
				phi = math.deg( math.rad( math.atan2( px, py ) ) - math.rad( math.atan2( Attachment.Ang:Forward().x, Attachment.Ang:Forward().y ) ) + 90 )
				px = math.cos(phi)*z
				py = math.sin(phi)*z
				
				draw.RoundedBox( 8, cx+px*radar.scale/2-4, cy+py*radar.scale/2-4, 4, 4, radar.ping_colour )
			end
		end
	end
	flir.OnThink = function( ent, active)
		if not active then return end
		local base = ent:GetVehicle()
		if not IsValid( base ) then return end
		local Angles = base:WorldToLocalAngles( ent:GetAimVector():Angle() )
		Angles:Normalize()

		local Pitch = math.Clamp( math.ApproachAngle( base:GetPoseParameter("cannon_pitch"), -Angles.p, 110*FrameTime() ), -28, 85 )
		local Yaw = math.ApproachAngle( base:GetPoseParameter("cannon_yaw"), Angles.y, 110*FrameTime() )

		if IsValid(ent:GetDriver()) and ent:GetDriver():lvsKeyDown("FREELOOK") then return end
		base:SetPoseParameter("cannon_yaw", Yaw )
		base:SetPoseParameter("cannon_pitch", Pitch )
	end
	self:AddWeapon( flir )

	local weapon = {}
	weapon.Icon = Material("lvs/weapons/mg.png")
	weapon.Ammo = 1470
	weapon.Delay = 0.02
	weapon.HeatRateUp = 0.35
	weapon.HeatRateDown = 0.35
	weapon.Attack = function( ent )
		local ID = self:LookupAttachment( "muzzle" )
		local Attachment = self:GetAttachment( ID )

		local bullet = {}
		bullet.Src 	= Attachment.Pos
		bullet.Dir 	= Attachment.Ang:Forward()
		bullet.Spread 	= Vector(0.028,0.028,0.028)
		bullet.EnableBallistics = true
		bullet.TracerName = "lvs_tracer_yellow"
		bullet.Force	= 5100
		bullet.HullSize 	= 15
		bullet.Damage	= 85
		bullet.SplashDamage = 25
		bullet.SplashDamageRadius = 70
		bullet.Velocity = 20720
		bullet.Attacker 	= ent:GetDriver()
		ent:LVSFireBullet( bullet )

		self:GetPhysicsObject():ApplyForceCenter(Attachment.Ang:Forward()*-25000)

		ParticleEffect("muzzleflash_m590_3rd",Attachment.Pos,Attachment.Ang,nil)
		util.ScreenShake( Attachment.Pos, 0.15, 1.5, 1, 350, true, nil )
		
		ent:ResetSequence("fire")

		ent:TakeAmmo( 1 )
	end
	weapon.OnThink = function( ent, active)
		if not active then return end
		local base = ent:GetVehicle()
		if not IsValid( base ) then return end
		local Angles = base:WorldToLocalAngles( ent:GetAimVector():Angle() )
		Angles:Normalize()

		local Pitch = math.Clamp( math.ApproachAngle( base:GetPoseParameter("cannon_pitch"), -Angles.p, 110*FrameTime() ), -28, 85 )
		local Yaw = math.ApproachAngle( base:GetPoseParameter("cannon_yaw"), Angles.y, 110*FrameTime() )

		if IsValid(ent:GetDriver()) and ent:GetDriver():lvsKeyDown("FREELOOK") then return end
		base:SetPoseParameter("cannon_yaw", Yaw )
		base:SetPoseParameter("cannon_pitch", Pitch )
	end
	weapon.StartAttack = function( ent )
		if not IsValid( ent.SNDTurret ) then return end
		ent.SNDTurret:Play()
	end
	weapon.FinishAttack = function( ent )
		if not IsValid( ent.SNDTurret ) then return end
		ent.SNDTurret:Stop()

		if not IsValid( ent.SNDTurretStop ) then return end
		ent.SNDTurretStop:PlayOnce( 100 + math.cos( CurTime() + self:EntIndex() * 1337 ) * 5 + math.Rand(-1,1), 1 )
	end
	weapon.HudPaint = function( ent, X, Y, ply )
		local ID = ent:LookupAttachment( "muzzle" )
		local Attachment = ent:GetAttachment( ID )

		if Attachment then
			local tr = util.TraceLine( {
				start = Attachment.Pos,
				endpos = Attachment.Pos + Attachment.Ang:Forward() * 500000,
				filter = ent:GetCrosshairFilterEnts()
			} )

			local Crosshair = tr.HitPos:ToScreen() 

			ent:PaintCrosshairOuter( Crosshair, Color(255,255,255,255) )
			ent:PaintCrosshairCenter( Crosshair, Color(255,255,255,255) )

			ent:LVSPaintHitMarker( Crosshair )

			if not ent:GetDriverSeat():GetThirdPersonMode() then
				if ply:lvsKeyDown("ZOOM") then
					local zoom_mat = Material( "models/sw/shared/sights/22" )
					local X = ScrW() * 0.5
					local Y = ScrH() * 0.5
					if self:GetFLIR() then
						local noise_mat = Material( "models/sw/shared/noise" )
						surface.SetDrawColor( Color(255,255,255,255) )
						surface.SetMaterial( noise_mat ) 
						surface.DrawTexturedRectRotated( X, Y, ScrW(), ScrH()*1.75, 0 )
					end
					surface.SetDrawColor( Color(255,255,255,255) )
					surface.SetMaterial( zoom_mat ) 
					surface.DrawTexturedRectRotated( X, Y, ScrW(), ScrH()*1.75, 0 )

					trtab = {}
					trtab.start = Attachment.Pos
					trtab.endpos = (Attachment.Pos + Attachment.Ang:Forward() * 900000)
					trtab.filter = self
					local tr = util.TraceLine(trtab)
					local range = (math.ceil(100*(tr.StartPos:Distance(tr.HitPos)*0.024))/100)
					if tr.HitSky then
						range = "-"
					else
						range = range.."m"
					end
					surface.SetTextColor( 255, 255, 255, 255 )
					surface.SetTextPos( (ScrW()*0.475), (ScrH()/1.75) )
					surface.SetFont("sw_digital")
					surface.DrawText( "RANGE: "..range )

					if IsValid(ent:GetDriverSeat():GetDriver()) then
						if not ent:GetDriverSeat():GetThirdPersonMode() then	
							if self:GetFLIR() then	
								hook.Add( "RenderScene", "XRay_ApplyMats", XRayMat )
								hook.Add( "RenderScreenspaceEffects", "XRay_RenderModify", XRayFX )
						
								DoXRay = true
							else
								hook.Remove( "RenderScene", "XRay_ApplyMats" )
								hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
								DoXRay = false
								for ent,mat in pairs( DefMats ) do
									if ent:IsValid() then
										ent:SetMaterial( mat )
									end
								end				
								for ent,clr in pairs( DefClrs ) do
									if ent:IsValid() then
										ent:SetRenderMode(RENDERMODE_TRANSALPHA)
										ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
									end
								end
								DefMats = {}
								DefClrs = {}
							end
						else
							hook.Remove( "RenderScene", "XRay_ApplyMats" )
							hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
							DoXRay = false
							for ent,mat in pairs( DefMats ) do
								if ent:IsValid() then
									ent:SetMaterial( mat )
								end
							end			
							for ent,clr in pairs( DefClrs ) do
								if ent:IsValid() then
									ent:SetRenderMode(RENDERMODE_TRANSALPHA)
									ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
								end
							end			
							DefMats = {}
							DefClrs = {}
						end
					end
				else
					hook.Remove( "RenderScene", "XRay_ApplyMats" )
					hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
					DoXRay = false
					for ent,mat in pairs( DefMats ) do
						if ent:IsValid() then
							ent:SetMaterial( mat )
						end
					end			
					for ent,clr in pairs( DefClrs ) do
						if ent:IsValid() then
							ent:SetRenderMode(RENDERMODE_TRANSALPHA)
							ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
						end
					end			
					DefMats = {}
					DefClrs = {}
				end
			else
				hook.Remove( "RenderScene", "XRay_ApplyMats" )
				hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
				DoXRay = false
				for ent,mat in pairs( DefMats ) do
					if ent:IsValid() then
						ent:SetMaterial( mat )
					end
				end			
				for ent,clr in pairs( DefClrs ) do
					if ent:IsValid() then
						ent:SetRenderMode(RENDERMODE_TRANSALPHA)
						ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
					end
				end			
				DefMats = {}
				DefClrs = {}
			end

			self:LVSPaintHitMarker( Crosshair )
		end

		local radar = {}
		radar.scale = ScrH()/4 -- 4 is scale
		radar.OffsetX = 16
		radar.OffsetY = ScrH()/3
		radar.x = ScrW()-radar.scale-radar.OffsetX
		radar.y = ScrH()-radar.scale-radar.OffsetY
		radar.radius = 35000
		radar.ping_colour = Color(0,255,0,255)
	
		self.NextPing = self.NextPing or 0
		local curtime = CurTime()
		local Pings = {}
		local vertices = {}
		for i=1,65 do
			local shift = math.fmod(CurTime()*0,360)
			local sizescale = 1
			local tab = {}
			tab.x = radar.x+radar.scale/2 + math.cos(math.rad((360/64)*i+shift)) * radar.scale/2 * 1
			tab.y = radar.y+radar.scale/2 + math.sin(math.rad((360/64)*i+shift)) * radar.scale/2 * 1
			tab.u = 0
			tab.v = 0
			table.insert(vertices,tab)
		end
		surface.SetTexture(surface.GetTextureID("vgui/white"))
		surface.SetDrawColor(0,100,0,255)
		surface.DrawPoly(vertices)
		draw.RoundedBox( 0, radar.x+radar.scale/2, radar.y, 1, radar.scale, Color(0,255,0,255) )
		draw.RoundedBox( 0, radar.x, radar.y+radar.scale/2, radar.scale, 1, Color(0,255,0,255) )
	
		for i, v in ipairs(ents.GetAll()) do
			local vdiff = v:GetPos()-self:GetPos()
			local dummy = nil
			if (vdiff:Length() > radar.radius) then dummy = nil else
				if (((v.LFS and v:GetEngineActive()) or (v.LVS and (v:GetVehicleType() == "helicopter" or v:GetVehicleType() == "plane")) or (v.isWacAircraft and v.active))) and v != self then
					table.insert(Pings,v)
				end
				if (v.Fired or v.IsRocket or v.Armed or v.Burnt) and v != self then
					table.insert(Pings,v)
				end
			end
		end
		for k, v in pairs( ents.FindByClass( "gtav_cm_flare" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "sw_flr" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "sw_flare_v3" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "misc_flare" ) ) do
			table.insert(Pings,v)
		end
	
		local count = table.Count(Pings)
		if ( count > 0 ) then
			for k,v in ipairs(Pings) do
				radar.ping_colour = Color(255,255,0,255)
	
				local cx = radar.x+radar.scale/2
				local cy = radar.y+radar.scale/2
				local vdiff = v:GetPos()-self:GetPos()
		
				local ID = self:LookupAttachment( "view" )
				local Attachment = self:GetAttachment( ID )
				px = (vdiff.x/radar.radius)
				py = (vdiff.y/radar.radius)
				z = math.sqrt( px*px + py*py )
				phi = math.deg( math.rad( math.atan2( px, py ) ) - math.rad( math.atan2( Attachment.Ang:Forward().x, Attachment.Ang:Forward().y ) ) + 90 )
				px = math.cos(phi)*z
				py = math.sin(phi)*z
				
				draw.RoundedBox( 8, cx+px*radar.scale/2-4, cy+py*radar.scale/2-4, 4, 4, radar.ping_colour )
			end
		end
	end
	self:AddWeapon( weapon )

	local weapon = {}
	weapon.Icon = Material("lvs/weapons/tank_noturret.png")
	weapon.Ammo = -1
	weapon.Delay = 0
	weapon.HeatRateUp = 0
	weapon.HeatRateDown = 0
	weapon.HudPaint = function( ent, X, Y, ply )
		local ID = ent:LookupAttachment( "muzzle" )
		local Attachment = ent:GetAttachment( ID )

		if Attachment then
			local tr = util.TraceLine( {
				start = Attachment.Pos,
				endpos = Attachment.Pos + Attachment.Ang:Forward() * 500000,
				filter = ent:GetCrosshairFilterEnts()
			} )

			local Crosshair = tr.HitPos:ToScreen() 

			ent:PaintCrosshairOuter( Crosshair, Color(255,255,255,255) )
			ent:PaintCrosshairCenter( Crosshair, Color(255,255,255,255) )

			ent:LVSPaintHitMarker( Crosshair )

			if not ent:GetDriverSeat():GetThirdPersonMode() then
				if ply:lvsKeyDown("ZOOM") then
					local zoom_mat = Material( "models/sw/shared/sights/22" )
					local X = ScrW() * 0.5
					local Y = ScrH() * 0.5
					if self:GetFLIR() then
						local noise_mat = Material( "models/sw/shared/noise" )
						surface.SetDrawColor( Color(255,255,255,255) )
						surface.SetMaterial( noise_mat ) 
						surface.DrawTexturedRectRotated( X, Y, ScrW(), ScrH()*1.75, 0 )
					end
					surface.SetDrawColor( Color(255,255,255,255) )
					surface.SetMaterial( zoom_mat ) 
					surface.DrawTexturedRectRotated( X, Y, ScrW(), ScrH()*1.75, 0 )

					trtab = {}
					trtab.start = Attachment.Pos
					trtab.endpos = (Attachment.Pos + Attachment.Ang:Forward() * 900000)
					trtab.filter = self
					local tr = util.TraceLine(trtab)
					local range = (math.ceil(100*(tr.StartPos:Distance(tr.HitPos)*0.024))/100)
					if tr.HitSky then
						range = "-"
					else
						range = range.."m"
					end
					surface.SetTextColor( 255, 255, 255, 255 )
					surface.SetTextPos( (ScrW()*0.475), (ScrH()/1.75) )
					surface.SetFont("sw_digital")
					surface.DrawText( "RANGE: "..range )

					if IsValid(ent:GetDriverSeat():GetDriver()) then
						if not ent:GetDriverSeat():GetThirdPersonMode() then	
							if self:GetFLIR() then	
								hook.Add( "RenderScene", "XRay_ApplyMats", XRayMat )
								hook.Add( "RenderScreenspaceEffects", "XRay_RenderModify", XRayFX )
						
								DoXRay = true
							else
								hook.Remove( "RenderScene", "XRay_ApplyMats" )
								hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
								DoXRay = false
								for ent,mat in pairs( DefMats ) do
									if ent:IsValid() then
										ent:SetMaterial( mat )
									end
								end				
								for ent,clr in pairs( DefClrs ) do
									if ent:IsValid() then
										ent:SetRenderMode(RENDERMODE_TRANSALPHA)
										ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
									end
								end
								DefMats = {}
								DefClrs = {}
							end
						else
							hook.Remove( "RenderScene", "XRay_ApplyMats" )
							hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
							DoXRay = false
							for ent,mat in pairs( DefMats ) do
								if ent:IsValid() then
									ent:SetMaterial( mat )
								end
							end			
							for ent,clr in pairs( DefClrs ) do
								if ent:IsValid() then
									ent:SetRenderMode(RENDERMODE_TRANSALPHA)
									ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
								end
							end			
							DefMats = {}
							DefClrs = {}
						end
					end
				else
					hook.Remove( "RenderScene", "XRay_ApplyMats" )
					hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
					DoXRay = false
					for ent,mat in pairs( DefMats ) do
						if ent:IsValid() then
							ent:SetMaterial( mat )
						end
					end			
					for ent,clr in pairs( DefClrs ) do
						if ent:IsValid() then
							ent:SetRenderMode(RENDERMODE_TRANSALPHA)
							ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
						end
					end			
					DefMats = {}
					DefClrs = {}
				end
			else
				hook.Remove( "RenderScene", "XRay_ApplyMats" )
				hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
				DoXRay = false
				for ent,mat in pairs( DefMats ) do
					if ent:IsValid() then
						ent:SetMaterial( mat )
					end
				end			
				for ent,clr in pairs( DefClrs ) do
					if ent:IsValid() then
						ent:SetRenderMode(RENDERMODE_TRANSALPHA)
						ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
					end
				end			
				DefMats = {}
				DefClrs = {}
			end

			self:LVSPaintHitMarker( Crosshair )
		end

		local radar = {}
		radar.scale = ScrH()/4 -- 4 is scale
		radar.OffsetX = 16
		radar.OffsetY = ScrH()/3
		radar.x = ScrW()-radar.scale-radar.OffsetX
		radar.y = ScrH()-radar.scale-radar.OffsetY
		radar.radius = 35000
		radar.ping_colour = Color(0,255,0,255)
	
		self.NextPing = self.NextPing or 0
		local curtime = CurTime()
		local Pings = {}
		local vertices = {}
		for i=1,65 do
			local shift = math.fmod(CurTime()*0,360)
			local sizescale = 1
			local tab = {}
			tab.x = radar.x+radar.scale/2 + math.cos(math.rad((360/64)*i+shift)) * radar.scale/2 * 1
			tab.y = radar.y+radar.scale/2 + math.sin(math.rad((360/64)*i+shift)) * radar.scale/2 * 1
			tab.u = 0
			tab.v = 0
			table.insert(vertices,tab)
		end
		surface.SetTexture(surface.GetTextureID("vgui/white"))
		surface.SetDrawColor(0,100,0,255)
		surface.DrawPoly(vertices)
		draw.RoundedBox( 0, radar.x+radar.scale/2, radar.y, 1, radar.scale, Color(0,255,0,255) )
		draw.RoundedBox( 0, radar.x, radar.y+radar.scale/2, radar.scale, 1, Color(0,255,0,255) )
	
		for i, v in ipairs(ents.GetAll()) do
			local vdiff = v:GetPos()-self:GetPos()
			local dummy = nil
			if (vdiff:Length() > radar.radius) then dummy = nil else
				if (((v.LFS and v:GetEngineActive()) or (v.LVS and (v:GetVehicleType() == "helicopter" or v:GetVehicleType() == "plane")) or (v.isWacAircraft and v.active))) and v != self then
					table.insert(Pings,v)
				end
				if (v.Fired or v.IsRocket or v.Armed or v.Burnt) and v != self then
					table.insert(Pings,v)
				end
			end
		end
		for k, v in pairs( ents.FindByClass( "gtav_cm_flare" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "sw_flr" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "sw_flare_v3" ) ) do
			table.insert(Pings,v)
		end
		for k, v in pairs( ents.FindByClass( "misc_flare" ) ) do
			table.insert(Pings,v)
		end
	
		local count = table.Count(Pings)
		if ( count > 0 ) then
			for k,v in ipairs(Pings) do
				radar.ping_colour = Color(255,255,0,255)
	
				local cx = radar.x+radar.scale/2
				local cy = radar.y+radar.scale/2
				local vdiff = v:GetPos()-self:GetPos()
		
				local ID = self:LookupAttachment( "view" )
				local Attachment = self:GetAttachment( ID )
				px = (vdiff.x/radar.radius)
				py = (vdiff.y/radar.radius)
				z = math.sqrt( px*px + py*py )
				phi = math.deg( math.rad( math.atan2( px, py ) ) - math.rad( math.atan2( Attachment.Ang:Forward().x, Attachment.Ang:Forward().y ) ) + 90 )
				px = math.cos(phi)*z
				py = math.sin(phi)*z
				
				draw.RoundedBox( 8, cx+px*radar.scale/2-4, cy+py*radar.scale/2-4, 4, 4, radar.ping_colour )
			end
		end
	end
	self:AddWeapon( weapon )
end

function ENT:OnRemoved()
	hook.Remove( "RenderScene", "XRay_ApplyMats" )
	hook.Remove( "RenderScreenspaceEffects", "XRay_RenderModify" )
	DoXRay = false
	for ent,mat in pairs( DefMats ) do
		if ent:IsValid() then
			ent:SetMaterial( mat )
		end
	end			
	for ent,clr in pairs( DefClrs ) do
		if ent:IsValid() then
			ent:SetRenderMode(RENDERMODE_TRANSALPHA)
			ent:SetColor(Color(clr.r, clr.g, clr.b, clr.a))
		end
	end			
	DefMats = {}
	DefClrs = {}
end