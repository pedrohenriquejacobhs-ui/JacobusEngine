package states.editors;

#if sys
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
#end

class OriginalAssetBackup
{
	public static function backup(relativeAsset:String, originalBytes:Dynamic):Bool
	{
		#if sys
		var backup = backupPath(relativeAsset);
		if(FileSystem.exists(backup))
			return true;

		var directory = Path.directory(backup);
		if(!FileSystem.exists(directory))
			FileSystem.createDirectory(directory);
		if(originalBytes != null)
		{
			File.saveBytes(backup, originalBytes);
			return true;
		}

		var original = originalAssetPath(relativeAsset);
		if(FileSystem.exists(original))
		{
			File.copy(original, backup);
			return true;
		}
		#end
		return false;
	}

	public static function restore(relativeAsset:String):Bool
	{
		#if sys
		var backup = backupPath(relativeAsset);
		if(!FileSystem.exists(backup))
			return false;
		var destination = originalAssetPath(relativeAsset);
		var directory = Path.directory(destination);
		if(!FileSystem.exists(directory))
			FileSystem.createDirectory(directory);
		File.copy(backup, destination);
		return true;
		#else
		return false;
		#end
	}

	public static function backupPath(relativeAsset:String):String
	{
		#if android
		return mobile.backend.StorageSystem.getDirectory() + "jacobus/backups/" + normalize(relativeAsset);
		#elseif sys
		return Sys.getCwd() + "jacobus/backups/" + normalize(relativeAsset);
		#else
		return "jacobus/backups/" + normalize(relativeAsset);
		#end
	}

	public static function originalAssetPath(relativeAsset:String):String
	{
		#if android
		return mobile.backend.StorageSystem.getAssetsDirectory() + "assets/" + normalize(relativeAsset);
		#else
		return normalize(relativeAsset);
		#end
	}

	public static function normalize(value:String):String
	{
		return value.replace('\\', '/').trim();
	}
}
