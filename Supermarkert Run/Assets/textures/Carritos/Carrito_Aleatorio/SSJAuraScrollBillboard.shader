Shader "Custom/SSJAuraStencilCutout"
{
    Properties
    {
        _MainTex ("Aura (PNG con Alpha)", 2D) = "white" {}
        [HDR] _Tint ("Tint HDR", Color) = (1.3, 1.15, 0.55, 0.9)

        _WaveSpeed ("Velocidad Onda", Float) = 9.0
        _WaveFreq ("Frecuencia Vertical", Float) = 12.0
        _DistortStrength ("Fuerza Distorsion", Range(0, 0.08)) = 0.025
        _SideWeight ("Peso Laterales", Range(0, 2)) = 1.4
        _TopPinStart ("Inicio Anclaje Punta (Y)", Range(0, 0.95)) = 0.65
        _TopPinAmount ("Fuerza Anclaje Punta", Range(0, 1)) = 0.9

        _FloatAmp ("Amplitud Flote", Float) = 0.025
        _FloatSpeed ("Velocidad Flote", Float) = 2.5

        _StencilRef ("Stencil Ref (Cuerpo)", Int) = 1
    }

    SubShader
    {
        Tags
        {
            "Queue" = "Transparent+5"
            "IgnoreProjector" = "True"
            "RenderType" = "Transparent"
            "DisableBatching" = "True"
        }
        LOD 100

        // No dibuja el aura donde el cuerpo escribió _StencilRef
        Stencil
        {
            Ref [_StencilRef]
            ReadMask 255
            WriteMask 255
            Comp NotEqual
            Pass Keep
            Fail Keep
            ZFail Keep
        }

        Pass
        {
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 2.5
            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
            };

            struct v2f
            {
                float2 uv : TEXCOORD0;
                float4 vertex : SV_POSITION;
            };

            sampler2D _MainTex;
            float4 _MainTex_ST;

            half4 _Tint;
            half _WaveSpeed;
            half _WaveFreq;
            half _DistortStrength;
            half _SideWeight;
            half _TopPinStart;
            half _TopPinAmount;
            half _FloatAmp;
            half _FloatSpeed;

            v2f vert(appdata v)
            {
                v2f o;

                float floatOffset = sin(_Time.y * _FloatSpeed) * _FloatAmp;

                float4 worldOrigin = mul(UNITY_MATRIX_M, float4(0, 0, 0, 1));
                worldOrigin.y += floatOffset;

                float4 viewPos = mul(UNITY_MATRIX_V, worldOrigin);
                float scaleX = length(UNITY_MATRIX_M._m00_m10_m20);
                float scaleY = length(UNITY_MATRIX_M._m01_m11_m21);

                viewPos.xyz += float3(v.vertex.x * scaleX, v.vertex.y * scaleY, 0);
                o.vertex = mul(UNITY_MATRIX_P, viewPos);
                o.uv = TRANSFORM_TEX(v.uv, _MainTex);
                return o;
            }

            half4 frag(v2f i) : SV_Target
            {
                half sideMask = saturate(abs(i.uv.x * 2.0h - 1.0h) * _SideWeight);
                half topFactor = saturate((i.uv.y - _TopPinStart) / max(0.001h, 1.0h - _TopPinStart));
                half pinMask = 1.0h - topFactor * _TopPinAmount;

                half wave = sin(i.uv.y * _WaveFreq - _Time.y * _WaveSpeed);
                half offset = wave * _DistortStrength * sideMask * pinMask;

                half2 uv = half2(saturate(i.uv.x + offset * 0.6h), saturate(i.uv.y + offset * 0.35h));
                half4 col = tex2D(_MainTex, uv) * _Tint;
                return col;
            }
            ENDCG
        }
    }
}