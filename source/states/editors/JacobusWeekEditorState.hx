package states.editors;

import backend.WeekData;

#if sys
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
#end

class JacobusWeekEditorState extends WeekEditorState
{
	var bannerPicker:AndroidImagePicker;
	var bannerStatus:FlxText;

	public function new(weekFile:WeekFile = null)
	{
		super(weekFile);
	}

	override function create()
	{
		super.create();
		bannerPicker = new AndroidImagePicker();
		backupOriginalWeek();

		bannerStatus = new FlxText(20, FlxG.height - 58, 560, "", 18);
		bannerStatus.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, LEFT,
			FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(bannerStatus);

		var importBanner = new PsychUIButton(20, FlxG.height - 92, "Import Week Banner", importBannerImage);
		importBanner.resize(190, 32);
		importBanner.scrollFactor.set();
		add(importBanner);

		var deleteWeek = new PsychUIButton(220, FlxG.height - 92, "Delete Custom Week", deleteCustomWeek);
		deleteWeek.resize(170, 32);
		deleteWeek.scrollFactor.set();
		add(deleteWeek);

		var restoreWeek = new PsychUIButton(400, FlxG.height - 92, "Restore Original Week", restoreOriginalWeek);
		restoreWeek.resize(190, 32);
		restoreWeek.scrollFactor.set();
		add(restoreWeek);
	}

	function backupOriginalWeek()
	{
		#if sys
		var name = WeekEditorState.weekFileName;
		var candidates:Array<String> = [
			OriginalAssetBackup.originalAssetPath("weeks/" + name + ".json"),
			Paths.mods("weeks/" + name + ".json"),
			mobile.backend.StorageSystem.getAssetsDirectory() + "assets/weeks/" + name + ".json"
		];
		for(path in candidates)
		{
			if(FileSystem.exists(path))
			{
				OriginalAssetBackup.backup("weeks/" + name + ".json", File.getBytes(path));
				break;
			}
		}
		#end
	}

	function importBannerImage()
	{
		bannerStatus.text = "Choose a banner image...";
		bannerPicker.open(function(base64:String, name:String)
		{
			try
			{
				var bitmap = SpriteImportManager.decode(base64);
				var output = SpriteImportManager.saveImportedImage(bitmap, "week_" + WeekEditorState.weekFileName + "_" + name);
				if(output.length > 0)
					bannerStatus.text = "Banner saved: " + output;
				else
					bannerStatus.text = "Banner could not be saved.";
			}
			catch(e:Dynamic)
			{
				bannerStatus.text = "Banner could not be imported.";
			}
		}, function()
		{
			bannerStatus.text = "Banner selection cancelled.";
		}, function()
		{
			bannerStatus.text = "Banner selection failed.";
		});
	}

	function deleteCustomWeek()
	{
		#if sys
		var deleted = false;
		var candidates:Array<String> = [];
		candidates.push(Paths.mods("weeks/" + WeekEditorState.weekFileName + ".json"));
		candidates.push(mobile.backend.StorageSystem.getDirectory() + "mods/weeks/" + WeekEditorState.weekFileName + ".json");
		candidates.push("assets/weeks/" + WeekEditorState.weekFileName + ".json");

		for(path in candidates)
		{
			if(FileSystem.exists(path))
			{
				FileSystem.deleteFile(path);
				deleted = true;
			}
		}
		bannerStatus.text = deleted ? "Custom week deleted." : "No custom week file found.";
		#else
		bannerStatus.text = "Deletion is unavailable on this target.";
		#end
	}

	function restoreOriginalWeek()
	{
		var relative = "weeks/" + WeekEditorState.weekFileName + ".json";
		if(OriginalAssetBackup.restore(relative))
			bannerStatus.text = "Original week JSON restored.";
		else
			bannerStatus.text = "No original week backup exists.";
	}
}
