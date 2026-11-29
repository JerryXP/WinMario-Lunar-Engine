#pragma header
uniform float force;
uniform bool downscroll;
uniform float yCorrection;
vec2 uv = openfl_TextureCoordv.xy;
void main(){
    float gwa = downscroll ? 1. : 0.;
    gl_FragColor = flixel_texture2D(bitmap, vec2(uv.x+sin((uv.y-gwa-yCorrection)*6.)*((uv.y-gwa+yCorrection)*2.*force), uv.y));
}