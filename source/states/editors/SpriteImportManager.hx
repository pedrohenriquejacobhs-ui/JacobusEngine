package states.editors;

#if sys
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
#end

import lime.graphics.Image;
import lime.graphics.ImageFileFormat;
import openfl.display.BitmapData;

class SpriteImportManager
{
	public static function decode(base64:String):BitmapData
	{
		var bytes = haxe.crypto.Base64.decode(base64);
		var image = Image.fromBytes(bytes);
		return BitmapData.fromImage(image);
	}

	public static function saveImportedImage(bitmap:BitmapData, fileName:String):String
	{
		#if sys
		var root = getEditorRoot();
		if(!FileSystem.exists(root))
			FileSystem.createDirectory(root);

		var safeName = sanitize(fileName);
		if(safeName == "")
			safeName = "jacobus_sprite.png";
		if(!safeName.toLowerCase().endsWith(".png"))
		{
			var dot = safeName.lastIndexOf(".");
			safeName = (dot > -1 ? safeName.substr(0, dot) : safeName) + ".png";
		}

		var output = Path.join([root, safeName]);
		var bytes = encodePng(bitmap);
		if(bytes != null)
			File.saveBytes(output, bytes);
		return output;
		#else
		return "";
		#end
	}

	public static function buildHorizontalSheet(bitmap:BitmapData, frameCount:Int):BitmapData
	{
		frameCount = frameCount > 0 ? frameCount : 1;
		var sheet = new BitmapData(bitmap.width * frameCount, bitmap.height, true, 0x00000000);
		for(i in 0...frameCount)
		{
			sheet.copyPixels(
				bitmap,
				new openfl.geom.Rectangle(0, 0, bitmap.width, bitmap.height),
				new openfl.geom.Point(i * bitmap.width, 0)
			);
		}
		return sheet;
	}

	public static function saveSpriteSheet(bitmap:BitmapData, fileName:String, frameCount:Int):String
	{
		var sheet = buildHorizontalSheet(bitmap, frameCount);
		var dot = fileName.lastIndexOf(".");
		var baseName = dot > -1 ? fileName.substr(0, dot) : fileName;
		return saveImportedImage(sheet, baseName + "_jacobus_sheet.png");
	}

	public static function getEditorRoot():String
	{
		#if android
		return mobile.backend.StorageSystem.getDirectory() + "jacobus/editor/sprites/";
		#elseif sys
		return Sys.getCwd() + "jacobus/editor/sprites/";
		#else
		return "jacobus/editor/sprites/";
		#end
	}

	public static function sanitize(value:String):String
	{
		value = value.trim();
		var result = "";
		for(i in 0...value.length)
		{
			var char = value.charAt(i);
			result += ~/[^a-zA-Z0-9._-]/.match(char) ? "_" : char;
		}
		return result;
	}

	#if sys
	private static function encodePng(bitmap:BitmapData):haxe.io.Bytes
	{
		try
		{
			var image = bitmap.image;
			if(image != null)
				return image.encode(ImageFileFormat.PNG);
		}
		catch(e:Dynamic) {}
		return null;
	}
	#end
}
