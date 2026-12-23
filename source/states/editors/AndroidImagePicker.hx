package states.editors;

#if android
import lime.system.JNI;
#end

class AndroidImagePicker
{
	public var imageBase64:String = null;
	public var fileName:String = null;
	public var completed(default, null):Bool = true;

	public var onSelected:String->String->Void;
	public var onCancelled:Void->Void;
	public var onError:Void->Void;

	#if android
	private static var _browseImages = JNI.createStaticMethod(
		'mobile.backend.java.FileUtils',
		'browseImages',
		'(Lorg/haxe/lime/HaxeObject;)V'
	);
	private var callback:Dynamic;
	#end

	public function new() {}

	public function open(onSelected:String->String->Void, ?onCancelled:Void->Void, ?onError:Void->Void):Void
	{
		if(!completed)
			throw "An image picker operation is already in progress.";

		this.onSelected = onSelected;
		this.onCancelled = onCancelled;
		this.onError = onError;
		completed = false;

		#if android
		callback = {
			onImageSelected: function(base64:String, name:String):Void
			{
				imageBase64 = base64;
				fileName = name;
				completed = true;
				if(onSelected != null)
					onSelected(base64, name);
			},
			onImageCancelled: function():Void
			{
				completed = true;
				if(onCancelled != null)
					onCancelled();
			},
			onImageError: function():Void
			{
				completed = true;
				if(onError != null)
					onError();
			}
		};
		_browseImages(callback);
		#else
		completed = true;
		if(onError != null)
			onError();
		#end
	}
}
