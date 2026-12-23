package states.editors;

typedef SpriteFrame =
{
	var name:String;
	var x:Int;
	var y:Int;
	var width:Int;
	var height:Int;
	var frameX:Int;
	var frameY:Int;
	var frameWidth:Int;
	var frameHeight:Int;
}

class SpriteSheetGenerator
{
	public static function generateXml(imageName:String, frames:Array<SpriteFrame>):String
	{
		var xml = new StringBuf();
		xml.add('<TextureAtlas imagePath="' + escapeXml(imageName) + '">\n');
		for(frame in frames)
		{
			xml.add('\t<SubTexture name="' + escapeXml(frame.name) + '"');
			xml.add(' x="' + frame.x + '" y="' + frame.y + '"');
			xml.add(' width="' + frame.width + '" height="' + frame.height + '"');
			xml.add(' frameX="' + frame.frameX + '" frameY="' + frame.frameY + '"');
			xml.add(' frameWidth="' + frame.frameWidth + '" frameHeight="' + frame.frameHeight + '" />\n');
		}
		xml.add('</TextureAtlas>\n');
		return xml.toString();
	}

	public static function escapeXml(value:String):String
	{
		if(value == null)
			return "";
		return value.replace('&', '&amp;').replace('"', '&quot;').replace('<', '&lt;').replace('>', '&gt;');
	}
}
