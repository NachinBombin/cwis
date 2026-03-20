include("shared.lua")
include("entities/lvs_tank_wheeldrive/modules/cl_tankview.lua")
function ENT:TankViewOverride( ply, pos, angles, fov, pod )
	if ply == self:GetDriver() then
		if pod:GetThirdPersonMode() then
			local ID = self:LookupAttachment( "view" )
			local Attachment = self:GetAttachment( ID )
			pos = Attachment.Pos-Attachment.Ang:Right()*25
		else
			local ID = self:LookupAttachment( "view" )
			local Attachment = self:GetAttachment( ID )
			pos = Attachment.Pos
			angles = Attachment.Ang

			if ply:lvsKeyDown("ZOOM") then
				local zIn = ply:KeyDown( IN_FORWARD ) and 1 or 0
				local zOut = ply:KeyDown( IN_BACK ) and 1 or 0
				self.curZoom = self.curZoom and math.Clamp(self.curZoom + (zOut - zIn) * FrameTime() * 150,10,90) or 0
				fov = self.curZoom
			end
		end
	end

	return pos, angles, fov
end