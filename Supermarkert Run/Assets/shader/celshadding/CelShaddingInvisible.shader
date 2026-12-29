Shader "Custom/CelShadingInvisibility_URP"
{
    Properties
    {
        _MainTex("Texture", 2D) = "white" {}
        _Color("Color", Color) = (1,1,1,1)

        [Header(Cel Shading)]
        _ShadowColor("Shadow Color", Color) = (0.3, 0.3, 0.3, 1)
        _ShadowThreshold("Shadow Threshold", Range(0, 1)) = 0.5
        _ShadowSmoothness("Shadow Smoothness", Range(0, 1)) = 0.05

        [Header(Rim Light)]
        _RimColor("Rim Color", Color) = (1, 1, 1, 1)
        _RimAmount("Rim Amount", Range(0, 1)) = 0.7
        _RimThreshold("Rim Threshold", Range(0, 1)) = 0.1

        [Header(Specular)]
        _SpecularColor("Specular Color", Color) = (1, 1, 1, 1)
        _Glossiness("Glossiness", Range(1, 100)) = 32
        _SpecularStrength("Specular Strength", Range(0, 1)) = 0.5

        [Header(Lights)]
        _AdditionalLightsStrength("Additional Lights Strength", Range(0, 3)) = 1
        _AmbientInfluence("Ambient Influence", Range(0, 1)) = 0
        _BakedLightsStrength("Baked Lights Strength", Range(0, 3)) = 1
        [IntRange] _BakedCelSteps("Baked Cel Steps (0 = smooth)", Range(0, 8)) = 0

        [Header(Outline)]
        _OutlineColor("Outline Color", Color) = (0, 0, 0, 1)
        _OutlineWidth("Outline Width", Range(0, 0.1)) = 0.005

        [Header(Visibility)]
        _Visibility("Visibility", Range(0, 1)) = 1

        [Header(Debug)]
        [Toggle] _DebugBaked("DEBUG: ver solo luz horneada (cian = sin lightmap)", Float) = 0
    }

    SubShader
    {
    HLSLINCLUDE
    // Descarta pixeles en un patron 4x4 segun la visibilidad
    void DitherClip(float2 pixel, float visibility)
    {
        if (visibility >= 0.96) return;

        static const float bayer[16] = { 0,8,2,10, 12,4,14,6, 3,11,1,9, 15,7,13,5 };
        uint2 p = uint2(pixel) % 4;
        clip(visibility - (bayer[p.y * 4 + p.x] + 0.5) / 16.0);
    }
    ENDHLSL

        Tags
        {
            "RenderType" = "Opaque"
            "RenderPipeline" = "UniversalPipeline"
            "Queue" = "Geometry"
        }

        // ============================================
        // PASS 1: Outline
        // ============================================
        Pass
        {
            Name "Outline"
            Tags { "LightMode" = "SRPDefaultUnlit" }
            Cull Front

            HLSLPROGRAM
            #pragma vertex OutlineVert
            #pragma fragment OutlineFrag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
            };

            struct Varyings
            {
                float4 positionHCS : SV_POSITION;
            };

            CBUFFER_START(UnityPerMaterial)
                float4 _MainTex_ST;
                float4 _Color;
                float4 _ShadowColor;
                float  _ShadowThreshold;
                float  _ShadowSmoothness;
                float4 _RimColor;
                float  _RimAmount;
                float  _RimThreshold;
                float4 _SpecularColor;
                float  _Glossiness;
                float  _SpecularStrength;
                float  _AdditionalLightsStrength;
                float  _AmbientInfluence;
                float  _BakedLightsStrength;
                float  _BakedCelSteps;
                float  _OutlineWidth;
                float4 _OutlineColor;
                float  _DebugBaked;
                float  _Visibility;
            CBUFFER_END

            Varyings OutlineVert(Attributes IN)
            {
                Varyings OUT;
                float3 normal = normalize(IN.normalOS);
                float3 outlinePosOS = IN.positionOS.xyz + normal * _OutlineWidth;
                OUT.positionHCS = TransformObjectToHClip(float4(outlinePosOS, 1.0).xyz);
                return OUT;
            }

            half4 OutlineFrag(Varyings IN) : SV_Target
            {
                DitherClip(IN.positionHCS.xy, _Visibility);
                return _OutlineColor;
            }
            ENDHLSL
        }

        // ============================================
        // PASS 2: Cel Shading Principal
        // ============================================
        Pass
        {
            Name "CelShading"
            Tags { "LightMode" = "UniversalForward" }
            Cull Back

            HLSLPROGRAM
            #pragma vertex CelVert
            #pragma fragment CelFrag

            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _ADDITIONAL_LIGHT_SHADOWS
            #pragma multi_compile_fragment _ _SHADOWS_SOFT
            #pragma multi_compile _ _FORWARD_PLUS _CLUSTER_LIGHT_LOOP
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile _ DIRLIGHTMAP_COMBINED
            #pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
            #pragma multi_compile _ SHADOWS_SHADOWMASK
            #pragma multi_compile_fog

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                float2 uv         : TEXCOORD0;
                float2 staticLightmapUV : TEXCOORD1;
            };

            struct Varyings
            {
                float4 positionHCS : SV_POSITION;
                float2 uv          : TEXCOORD0;
                float3 normalWS    : TEXCOORD1;
                float3 positionWS  : TEXCOORD2;
                float4 shadowCoord : TEXCOORD3;
                float2 lightmapUV  : TEXCOORD4;
            };

            TEXTURE2D(_MainTex);
            SAMPLER(sampler_MainTex);

            CBUFFER_START(UnityPerMaterial)
                float4 _MainTex_ST;
                float4 _Color;
                float4 _ShadowColor;
                float  _ShadowThreshold;
                float  _ShadowSmoothness;
                float4 _RimColor;
                float  _RimAmount;
                float  _RimThreshold;
                float4 _SpecularColor;
                float  _Glossiness;
                float  _SpecularStrength;
                float  _AdditionalLightsStrength;
                float  _AmbientInfluence;
                float  _BakedLightsStrength;
                float  _BakedCelSteps;
                float  _OutlineWidth;
                float4 _OutlineColor;
                float  _DebugBaked;
                float  _Visibility;
            CBUFFER_END

            Varyings CelVert(Attributes IN)
            {
                Varyings OUT;

                VertexPositionInputs posInputs  = GetVertexPositionInputs(IN.positionOS.xyz);
                VertexNormalInputs   normInputs = GetVertexNormalInputs(IN.normalOS);

                OUT.positionHCS = posInputs.positionCS;
                OUT.positionWS  = posInputs.positionWS;
                OUT.normalWS    = normInputs.normalWS;
                OUT.uv          = TRANSFORM_TEX(IN.uv, _MainTex);
                OUT.shadowCoord = GetShadowCoord(posInputs);

                #if defined(LIGHTMAP_ON)
                    OUT.lightmapUV = IN.staticLightmapUV * unity_LightmapST.xy + unity_LightmapST.zw;
                #else
                    OUT.lightmapUV = float2(0, 0);
                #endif

                return OUT;
            }

            // Acumula la contribucion cel de UNA luz (principal o adicional)
            void AccumulateCelLight(Light light, float3 normalWS, float3 viewDirWS, float rimMask,
                                    float strength,
                                    inout float3 litAcc, inout float3 specAcc, inout float3 rimAcc)
            {
                float  atten    = light.distanceAttenuation * light.shadowAttenuation;
                float3 radiance = light.color * atten * strength;

                float NdotL = dot(normalWS, light.direction);

                // Banda cel
                float band = smoothstep(_ShadowThreshold - _ShadowSmoothness,
                                        _ShadowThreshold + _ShadowSmoothness,
                                        NdotL);
                litAcc += radiance * band;

                // Rim (solo donde llega luz)
                rimAcc += rimMask * pow(max(NdotL, 0.0), _RimThreshold) * radiance;

                // Specular cel
                float3 halfVector = normalize(light.direction + viewDirWS);
                float  NdotH = dot(normalWS, halfVector);
                float  specularIntensity = pow(max(NdotH, 0.0), _Glossiness * _Glossiness);
                float  specularBand = smoothstep(0.005, 0.01, specularIntensity);
                specAcc += specularBand * radiance;
            }

            half4 CelFrag(Varyings IN) : SV_Target
            {
                DitherClip(IN.positionHCS.xy, _Visibility);
                // Textura base
                half4 texColor = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, IN.uv) * _Color;

                // Vectores
                float3 normalWS  = normalize(IN.normalWS);
                float3 viewDirWS = normalize(GetWorldSpaceViewDir(IN.positionWS));

                float rimDot  = 1.0 - saturate(dot(viewDirWS, normalWS));
                float rimMask = smoothstep(_RimAmount - 0.01, _RimAmount + 0.01, rimDot);

                float3 litAcc  = 0;
                float3 specAcc = 0;
                float3 rimAcc  = 0;

                // ---------- Luz principal ----------
                float4 shadowCoord = TransformWorldToShadowCoord(IN.positionWS);
                half4  shadowMask  = SAMPLE_SHADOWMASK(IN.lightmapUV);
                Light  mainLight   = GetMainLight(shadowCoord, IN.positionWS, shadowMask);
                AccumulateCelLight(mainLight, normalWS, viewDirWS, rimMask, 1.0,
                                   litAcc, specAcc, rimAcc);

                // ---------- Luces adicionales (point / spot / directionales extra) ----------
                #if defined(_ADDITIONAL_LIGHTS) || defined(_ADDITIONAL_LIGHTS_VERTEX) || defined(_FORWARD_PLUS) || defined(_CLUSTER_LIGHT_LOOP)

                    InputData inputData = (InputData)0;
                    inputData.positionWS = IN.positionWS;
                    inputData.normalWS   = normalWS;
                    inputData.viewDirectionWS = viewDirWS;
                    inputData.normalizedScreenSpaceUV = GetNormalizedScreenSpaceUV(IN.positionHCS);

                    #if USE_FORWARD_PLUS || USE_CLUSTER_LIGHT_LOOP || defined(_FORWARD_PLUS) || defined(_CLUSTER_LIGHT_LOOP)
                        // Forward+ / Cluster: las directionales adicionales se procesan aparte
                        for (uint dirIndex = 0; dirIndex < min(URP_FP_DIRECTIONAL_LIGHTS_COUNT, MAX_VISIBLE_LIGHTS); dirIndex++)
                        {
                            Light dirLight = GetAdditionalLight(dirIndex, IN.positionWS, shadowMask);
                            AccumulateCelLight(dirLight, normalWS, viewDirWS, rimMask,
                                               _AdditionalLightsStrength, litAcc, specAcc, rimAcc);
                        }
                    #endif

                    uint pixelLightCount = GetAdditionalLightsCount();
                    LIGHT_LOOP_BEGIN(pixelLightCount)
                        Light addLight = GetAdditionalLight(lightIndex, IN.positionWS, shadowMask);
                        AccumulateCelLight(addLight, normalWS, viewDirWS, rimMask,
                                           _AdditionalLightsStrength, litAcc, specAcc, rimAcc);
                    LIGHT_LOOP_END

                #endif

                // ---------- Luz horneada (lightmap) ----------
                // Objetos estaticos: las luces en modo Baked llegan por el lightmap
                #if defined(LIGHTMAP_ON)
                    float3 bakedGI = SampleLightmap(IN.lightmapUV, 0, normalWS);

                    // Cel opcional: cuantiza la luminosidad horneada en escalones
                    if (_BakedCelSteps > 0.5)
                    {
                        float lum = max(dot(bakedGI, float3(0.2126, 0.7152, 0.0722)), 1e-4);
                        float q   = floor(lum * _BakedCelSteps + 0.5) / _BakedCelSteps;
                        bakedGI  *= q / lum;
                    }
                    litAcc += bakedGI * _BakedLightsStrength;
                #endif

                // ---------- DEBUG: ver solo lightmap ----------
                // con color -> usa lightmap | cian -> NO usa lightmap | negro -> lightmap sin luz
                if (_DebugBaked > 0.5)
                {
                    #if defined(LIGHTMAP_ON)
                        return half4(bakedGI, 1);
                    #else
                        return half4(0, 1, 1, 1);
                    #endif
                }

                // ---------- Combinar ----------
                #if defined(LIGHTMAP_ON)
                    float3 ambient = float3(1, 1, 1);   // el lightmap ya incluye la luz indirecta
                #else
                    float3 ambient = lerp(float3(1, 1, 1), SampleSH(normalWS), _AmbientInfluence);
                #endif
                float3 shadowTerm = _ShadowColor.rgb * ambient;

                // Zona oscura = ShadowColor; zona iluminada = color de las luces
                float3 diffuse = shadowTerm + litAcc * (1.0 - shadowTerm);

                half4 finalColor;
                finalColor.rgb = texColor.rgb * diffuse;
                finalColor.rgb += rimAcc * _RimColor.rgb;
                finalColor.rgb += specAcc * _SpecularColor.rgb * _SpecularStrength;
                finalColor.a = texColor.a;

                return finalColor;
            }
            ENDHLSL
        }

        // ============================================
        // PASS 3: Shadow Caster
        // ============================================
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Back

            HLSLPROGRAM
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment
            #pragma multi_compile_shadowcaster

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/SurfaceInput.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/ShadowCasterPass.hlsl"
            ENDHLSL
        }

        // ============================================
        // PASS 4: Depth Only
        // ============================================
        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }
            ZWrite On
            ColorMask R
            Cull Back

            HLSLPROGRAM
            #pragma vertex DepthVert
            #pragma fragment DepthFrag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _MainTex_ST;
                float4 _Color;
                float4 _ShadowColor;
                float  _ShadowThreshold;
                float  _ShadowSmoothness;
                float4 _RimColor;
                float  _RimAmount;
                float  _RimThreshold;
                float4 _SpecularColor;
                float  _Glossiness;
                float  _SpecularStrength;
                float  _AdditionalLightsStrength;
                float  _AmbientInfluence;
                float  _BakedLightsStrength;
                float  _BakedCelSteps;
                float  _OutlineWidth;
                float4 _OutlineColor;
                float  _DebugBaked;
                float  _Visibility;
            CBUFFER_END

            float4 DepthVert(float4 positionOS : POSITION) : SV_POSITION
            {
                return TransformObjectToHClip(positionOS.xyz);
            }

            half DepthFrag(float4 positionHCS : SV_POSITION) : SV_Target
            {
                DitherClip(positionHCS.xy, _Visibility);
                return positionHCS.z;
            }
            ENDHLSL
        }

        // ============================================
        // META: usado por el baker de Unity (albedo para color/rebote de luz)
        // ============================================
        Pass
        {
            Name "Meta"
            Tags { "LightMode" = "Meta" }
            Cull Off

            HLSLPROGRAM
            #pragma vertex MetaVert
            #pragma fragment MetaFrag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/MetaInput.hlsl"

            struct MetaAttributes
            {
                float4 positionOS : POSITION;
                float2 uv0        : TEXCOORD0;
                float2 uv1        : TEXCOORD1;
                float2 uv2        : TEXCOORD2;
            };

            struct MetaVaryings
            {
                float4 positionCS : SV_POSITION;
                float2 uv         : TEXCOORD0;
            };

            TEXTURE2D(_MainTex);
            SAMPLER(sampler_MainTex);

            CBUFFER_START(UnityPerMaterial)
                float4 _MainTex_ST;
                float4 _Color;
                float4 _ShadowColor;
                float  _ShadowThreshold;
                float  _ShadowSmoothness;
                float4 _RimColor;
                float  _RimAmount;
                float  _RimThreshold;
                float4 _SpecularColor;
                float  _Glossiness;
                float  _SpecularStrength;
                float  _AdditionalLightsStrength;
                float  _AmbientInfluence;
                float  _BakedLightsStrength;
                float  _BakedCelSteps;
                float  _OutlineWidth;
                float4 _OutlineColor;
                float  _DebugBaked;
                float  _Visibility;
            CBUFFER_END

            MetaVaryings MetaVert(MetaAttributes input)
            {
                MetaVaryings output;
                output.positionCS = MetaVertexPosition(input.positionOS, input.uv1, input.uv2,
                                                       unity_LightmapST, unity_DynamicLightmapST);
                output.uv = TRANSFORM_TEX(input.uv0, _MainTex);
                return output;
            }

            half4 MetaFrag(MetaVaryings input) : SV_Target
            {
                half4 texColor = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, input.uv) * _Color;

                MetaInput metaInput = (MetaInput)0;
                metaInput.Albedo   = texColor.rgb;
                metaInput.Emission = 0;
                return MetaFragment(metaInput);
            }
            ENDHLSL
        }
    }

    FallBack "Universal Render Pipeline/Lit"
}