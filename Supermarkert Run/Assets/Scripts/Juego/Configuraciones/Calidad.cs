using System.Collections;
using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using UnityEngine.UI;

public class Calidad : MonoBehaviour
{
    [SerializeField] Toggle Luces;
    [SerializeField] TMP_Dropdown calidad;
    [SerializeField] TMP_Dropdown TMPIdioma;
    //[SerializeField] GameObject Sombra_Falsa;
    [SerializeField] Sombras Sombra;
    [SerializeField] GameObject Sol;
    [SerializeField] GameObject Luz_Dinamica;
    const float renderizado_normal = 0.8f;
    const float renderizado_bajo = 0.65f;
    public enum NivelCalidad
    {
        VeryLow = 0,
        Low = 1,
        Medium = 2,
        High = 3,
        VeryHigh = 4,
        Ultra = 5
    }
    //[SerializeField] Idioma idioma;
    //List<Idioma> idiomas;

    [SerializeField] private AudioSource Click_Botones;

    private void Start()
    {
        //Idioma[] _idiomas = FindObjectsByType<Idioma>(FindObjectsSortMode.InstanceID);
        //idiomas = new(_idiomas);
        calidad.value = PlayerPrefs.GetInt("Calidad",QualitySettings.GetQualityLevel());
        TMPIdioma.value = PlayerPrefs.GetInt("idioma", 0);
        Idioma.SetLengua((Idioma.Lengua)TMPIdioma.value);
        //foreach(Idioma idioma in idiomas)
            //idioma.AsignarLenguajeATextos();
        QualitySettings.shadows = UnityEngine.ShadowQuality.Disable;
        AjustarRenderizado();
    }

    public  void Ajustar_Calidad()
    {
        QualitySettings.SetQualityLevel(calidad.value);
        PlayerPrefs.SetInt("Calidad", QualitySettings.GetQualityLevel());
        AjustarRenderizado();
    }

    public void Eleccion_Idioma()
    {
        Click_Botones.Play();
        PlayerPrefs.SetInt("idioma", TMPIdioma.value);
        Idioma.SetLengua((Idioma.Lengua)TMPIdioma.value);
    }

    private void AjustarRenderizado()
    {
        var urpAsset = GraphicsSettings.currentRenderPipeline as UniversalRenderPipelineAsset;

        if (urpAsset != null)
        {
            urpAsset.renderScale = calidad.value <= (int)NivelCalidad.Low ? 
                renderizado_bajo : renderizado_normal;
        }
    }

}
