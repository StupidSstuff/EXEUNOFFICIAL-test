package shaders;

import flixel.system.FlxAssets.FlxShader;

// wooo I made this :] -Neb

class BlueMaskShader extends FlxShader
{

  @:glFragmentSource('
    #pragma header
    uniform sampler2D mask;
    void main()
    {
    	vec2 uv = openfl_TextureCoordv;

    	vec4 base = flixel_texture2D(bitmap, uv);
      vec4 maskColor = flixel_texture2D(mask, uv);
    	float alpha = 1.0 - (maskColor.b * maskColor.a);

    	gl_FragColor = vec4(base.rgb*alpha*base.a, alpha*base.a);
    }

  ')
  public function new()
  {
    super();
  }
}
