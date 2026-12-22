package shaders;

import flixel.system.FlxAssets.FlxShader;
import flixel.addons.display.FlxRuntimeShader;
import lime.app.Application;
import openfl.display.Shader;

class ErrorHandledShader extends FlxShader implements IErrorHandler
{
	public var shaderName:String = '';
	public dynamic function onError(error:Dynamic):Void {}

	public function new(?shaderName:String)
	{
		this.shaderName = shaderName;
		super();
		ErrorHandledShader.register(this, this.glVertexSource, this.glFragmentSource);
	}

	public static function crashSave(shaderName:String, error:Dynamic, onError:Dynamic):Void
	{
		if (shaderName == null) shaderName = 'unnamed';
		var alertTitle:String = 'Error on Shader: "$shaderName"';

		trace(error);

		#if !debug
		// Save a crash log on Release builds.
		var dateNow:String = Date.now().toString().replace(" ", "_").replace(":", "'");
		var crashDir:String = #if switch backend.SwitchStorage.LOGS #elseif mac backend.CoolUtil.userDataDir('crash/') #else './crash/' #end;
		var crashLogPath:String = crashDir + 'shader_${shaderName}_${dateNow}.txt';
		try
		{
			if (!FileSystem.exists(crashDir))
				FileSystem.createDirectory(crashDir);

			File.saveContent(crashLogPath, Std.string(error));
			Application.current.window.alert('Error log saved at: $crashLogPath', alertTitle);
		}
		catch (e)
		{
			trace(e);
			Application.current.window.alert("Couldn't save the error log, check the trace log instead.", alertTitle);
		}
		#else
		Application.current.window.alert("Error logs aren't created on debug builds, check the trace log instead.", alertTitle);
		#end

		if (onError != null)
			onError(error);
	}

	private static var registeredShaders:Array<{
		handler:IErrorHandler,
		vertexSource:String,
		fragmentSource:String
	}> = [];

	private static var errorHookInstalled:Bool = installErrorHook();

	private static function installErrorHook():Bool
	{
		// The current OpenFL fork reports compile failures through this hook.
		// Keep the original per-shader callback by matching the reported source
		// against the source registered by each ErrorHandledShader instance.
		Shader.onShaderError = handleShaderError;
		return true;
	}

	public static function register(handler:IErrorHandler, vertexSource:String, fragmentSource:String):Void
	{
		registeredShaders.push({
			handler: handler,
			vertexSource: vertexSource == null ? '' : vertexSource,
			fragmentSource: fragmentSource == null ? '' : fragmentSource
		});
	}

	private static function handleShaderError(errorMessage:String, shaderType:String):Void
	{
		var best:IErrorHandler = null;
		var bestScore:Int = 0;
		var isVertex:Bool = shaderType != null && shaderType.toLowerCase().indexOf('vertex') != -1;

		for (entry in registeredShaders)
		{
			var source = isVertex ? entry.vertexSource : entry.fragmentSource;
			var score = sourceMatchScore(source, errorMessage);
			if (score > bestScore)
			{
				bestScore = score;
				best = entry.handler;
			}
		}

		if (best != null)
			crashSave(best.shaderName, errorMessage, best.onError);
		else
			crashSave('unmatched ' + shaderType + ' shader', errorMessage, null);
	}

	private static function sourceMatchScore(source:String, errorMessage:String):Int
	{
		if (source == null || source.length == 0 || errorMessage == null)
			return 0;

		var score:Int = 0;
		for (line in source.split("\n"))
		{
			var normalized = StringTools.trim(line);
			// OpenFL's formatted diagnostic includes the source lines around
			// the failing line. Ignore short/common GLSL tokens to reduce
			// accidental matches between unrelated shaders.
			if (normalized.length >= 12 && errorMessage.indexOf(normalized) != -1)
				score += normalized.length;
		}
		return score;
	}
}

class ErrorHandledRuntimeShader extends FlxRuntimeShader implements IErrorHandler
{
	public var shaderName:String = '';
	public dynamic function onError(error:Dynamic):Void {}

	public function new(?shaderName:String, ?fragmentSource:String, ?vertexSource:String)
	{
		this.shaderName = shaderName;
		super(fragmentSource, vertexSource);
		ErrorHandledShader.register(this, this.glVertexSource, this.glFragmentSource);
	}
}

interface IErrorHandler
{
	public var shaderName:String;
	public dynamic function onError(error:Dynamic):Void;
}
