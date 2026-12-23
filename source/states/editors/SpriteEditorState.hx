package states.editors;

import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import openfl.geom.Point;
import haxe.Json;
import states.editors.SpriteSheetGenerator;

#if sys
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
#end

class SpriteEditorState extends MusicBeatState implements PsychUIEventHandler.PsychUIEvent
{
	var preview:FlxSprite;
	var statusText:FlxText;
	var ui:PsychUIBox;
	var imagePicker:AndroidImagePicker;
	var importedBitmap:BitmapData;
	var currentFileName:String = "jacobus_sprite.png";
	var scaleValue:Float = 1.0;
	var offsetX:Float = 0;
	var offsetY:Float = 0;
	var frameCount:Int = 1;
	var frameWidth:Int = 0;
	var frameHeight:Int = 0;
	var fps:Int = 24;
	var frames:Array<SpriteFrame> = [];
	var scaleStepper:PsychUINumericStepper;
	var offsetXStepper:PsychUINumericStepper;
	var offsetYStepper:PsychUINumericStepper;
	var frameStepper:PsychUINumericStepper;
	var fpsStepper:PsychUINumericStepper;

	override function create()
	{
		FlxG.camera.bgColor = 0xFF202020;
		FlxG.mouse.visible = true;
		imagePicker = new AndroidImagePicker();

		var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF202020);
		bg.scrollFactor.set();
		add(bg);

		preview = new FlxSprite(150, 120).makeGraphic(1, 1, 0x00000000);
		preview.antialiasing = ClientPrefs.data.antialiasing;
		add(preview);

		statusText = new FlxText(20, 20, 700, "Jacobus Sprite Editor", 22);
		statusText.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE);
		add(statusText);

		buildUI();
		#if mobile
		addVirtualPad('LEFT_FULL', 'A_B');
		#end
		super.create();
	}

	function buildUI()
	{
		ui = new PsychUIBox(FlxG.width - 330, 60, 310, 560, ['Sprite', 'Frames']);
		ui.scrollFactor.set();
		add(ui);

		var tab = ui.getTab('Sprite').menu;
		tab.add(new FlxText(10, 8, 280, 'IMPORT AND TRANSFORM'));

		var importButton = new PsychUIButton(10, 35, "Import PNG/JPG/WebP", importImage);
		importButton.resize(280, 32);
		tab.add(importButton);

		var cropButton = new PsychUIButton(10, 72, "Crop 10%", cropCenter);
		cropButton.resize(135, 32);
		tab.add(cropButton);

		var resetTransform = new PsychUIButton(155, 72, "Reset Transform", function()
		{
			scaleValue = 1;
			offsetX = 0;
			offsetY = 0;
			applyTransform();
		});
		resetTransform.resize(135, 32);
		tab.add(resetTransform);

		var saveButton = new PsychUIButton(10, 109, "Save Edited Sprite", saveSprite);
		saveButton.resize(280, 32);
		tab.add(saveButton);

		var restoreButton = new PsychUIButton(10, 146, "Restore Original", restoreOriginal);
		restoreButton.resize(280, 32);
		tab.add(restoreButton);

		scaleStepper = new PsychUINumericStepper(10, 190, 0.05, 1, 0.05, 10, 2);
		offsetXStepper = new PsychUINumericStepper(140, 190, 10, 0, -2000, 2000, 0);
		offsetYStepper = new PsychUINumericStepper(210, 190, 10, 0, -2000, 2000, 0);
		tab.add(new FlxText(10, 214, 280, 'Scale / X Offset / Y Offset'));
		tab.add(scaleStepper);
		tab.add(offsetXStepper);
		tab.add(offsetYStepper);

		var frameTab = ui.getTab('Frames').menu;
		frameTab.add(new FlxText(10, 8, 280, 'ANIMATION FRAMES'));
		var previewButton = new PsychUIButton(10, 35, "Play Idle", previewAnimation);
		previewButton.resize(280, 32);
		frameTab.add(previewButton);

		var exportButton = new PsychUIButton(10, 72, "Generate XML", exportXml);
		exportButton.resize(280, 32);
		frameTab.add(exportButton);

		frameStepper = new PsychUINumericStepper(10, 116, 1, 1, 1, 256, 0);
		fpsStepper = new PsychUINumericStepper(150, 116, 1, 24, 1, 120, 0);
		frameTab.add(new FlxText(10, 140, 280, 'Frame Count / FPS'));
		frameTab.add(frameStepper);
		frameTab.add(fpsStepper);
	}

	function importImage()
	{
		statusText.text = "Choose an image...";
		imagePicker.open(function(base64:String, name:String)
		{
			try
			{
				var extension = name.toLowerCase();
				if(!extension.endsWith(".png") && !extension.endsWith(".jpg") &&
				   !extension.endsWith(".jpeg") && !extension.endsWith(".webp"))
				{
					statusText.text = "Unsupported image format.";
					return;
				}

				importedBitmap = SpriteImportManager.decode(base64);
				currentFileName = name;
				frameWidth = importedBitmap.width;
				frameHeight = importedBitmap.height;
				preview.loadGraphic(importedBitmap);
				preview.updateHitbox();
				preview.setPosition(150 + offsetX, 120 + offsetY);
				rebuildFrames();
				statusText.text = "Imported: " + name + "\n" + importedBitmap.width + "x" + importedBitmap.height;
			}
			catch(e:Dynamic)
			{
				statusText.text = "Could not decode image.";
				trace(e);
			}
		}, function()
		{
			statusText.text = "Image selection cancelled.";
		}, function()
		{
			statusText.text = "Image selection failed.";
		});
	}

	function cropCenter()
	{
		if(importedBitmap == null)
			return;

		var marginX = Std.int(importedBitmap.width * 0.05);
		var marginY = Std.int(importedBitmap.height * 0.05);
		var width = importedBitmap.width - marginX * 2;
		var height = importedBitmap.height - marginY * 2;
		if(width <= 0 || height <= 0)
			return;

		var cropped = new BitmapData(width, height, true, 0x00000000);
		cropped.copyPixels(importedBitmap, new Rectangle(marginX, marginY, width, height), new Point(0, 0));
		importedBitmap = cropped;
		frameWidth = width;
		frameHeight = height;
		preview.loadGraphic(importedBitmap);
		rebuildFrames();
		statusText.text = "Cropped 10%: " + width + "x" + height;
	}

	function applyTransform()
	{
		if(importedBitmap == null)
			return;
		preview.scale.set(scaleValue, scaleValue);
		preview.updateHitbox();
		preview.setPosition(150 + offsetX, 120 + offsetY);
	}

	function rebuildFrames()
	{
		frames = [];
		for(i in 0...frameCount)
		{
			frames.push({
				name: "idle" + StringTools.lpad(Std.string(i), "0", 4),
				x: i * frameWidth,
				y: 0,
				width: frameWidth,
				height: frameHeight,
				frameX: 0,
				frameY: 0,
				frameWidth: frameWidth,
				frameHeight: frameHeight
			});
		}
	}

	function previewAnimation()
	{
		if(importedBitmap == null)
			return;
		rebuildFrames();
		var sheet = SpriteImportManager.buildHorizontalSheet(importedBitmap, frameCount);
		var indices:Array<Int> = [];
		for(i in 0...frameCount)
			indices.push(i);
		preview.loadGraphic(sheet, true, frameWidth, frameHeight);
		preview.animation.add("idle", indices, fps, true);
		preview.animation.play("idle", true);
		statusText.text = "Playing idle animation.";
	}

	function saveSprite()
	{
		if(importedBitmap == null)
		{
			statusText.text = "Import an image first.";
			return;
		}
		var output = SpriteImportManager.saveImportedImage(importedBitmap, currentFileName);
		if(output.length > 0)
			statusText.text = "Saved editable copy:\n" + output;
		else
			statusText.text = "Could not save editable copy.";
	}

	function exportXml()
	{
		if(importedBitmap == null)
		{
			statusText.text = "Import an image first.";
			return;
		}
		rebuildFrames();
		var xml = SpriteSheetGenerator.generateXml(currentFileName, frames);
		#if sys
		var root = SpriteImportManager.getEditorRoot();
		if(!FileSystem.exists(root))
			FileSystem.createDirectory(root);
		var sheetOutput = SpriteImportManager.saveSpriteSheet(importedBitmap, currentFileName, frameCount);
		var baseName = currentFileName.substr(0, currentFileName.lastIndexOf(".") > -1 ? currentFileName.lastIndexOf(".") : currentFileName.length);
		var output = root + baseName + ".xml";
		File.saveContent(output, xml);
		statusText.text = "Generated sheet:\n" + sheetOutput + "\nXML:\n" + output;
		#else
		statusText.text = "XML export is unavailable on this target.";
		#end
	}

	function restoreOriginal()
	{
		var relative = "images/" + currentFileName;
		if(OriginalAssetBackup.restore(relative))
			statusText.text = "Original asset restored.";
		else
			statusText.text = "No original backup exists.";
	}

	public function UIEvent(id:String, sender:Dynamic):Void
	{
		if(id == PsychUINumericStepper.CHANGE_EVENT)
		{
			if(sender == scaleStepper)
				scaleValue = scaleStepper.value;
			else if(sender == offsetXStepper)
				offsetX = offsetXStepper.value;
			else if(sender == offsetYStepper)
				offsetY = offsetYStepper.value;
			else if(sender == frameStepper)
				frameCount = Std.int(frameStepper.value);
			else if(sender == fpsStepper)
				fps = Std.int(fpsStepper.value);

			applyTransform();
			rebuildFrames();
		}
	}

	override function update(elapsed:Float)
	{
		if(FlxG.keys.justPressed.ESCAPE #if android || FlxG.android.justReleased.BACK #end)
			MusicBeatState.switchState(new MasterEditorMenu());
		super.update(elapsed);
	}
}
